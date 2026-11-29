--!strict

const Players = game:GetService("Players")

const WalletNetwork = require("./WalletNetwork")
const WalletSharedService = require("./WalletSharedService")

-- Each player's transfers are this many seconds apart at least.
const TRANSFER_COOLDOWN = 0.5

local Module = setmetatable({}, WalletSharedService)

local startingCash = 0
local balances: { [Player]: number? } = {}
-- Balances of players who left during this run, so rejoining can't mint
-- fresh starting cash.
local leftBalances: { [number]: number? } = {}
local lastTransferAt: { [Player]: number? } = {}

local function setBalance(player: Player, amount: number)
	balances[player] = amount
	player:SetAttribute(WalletSharedService.CashAttribute, amount)
end

--[[
	Sets the cash each wallet holds when its player joins and when ResetAll
	runs.
]]
function Module:SetStartingCash(amount: number)
	assert(amount >= 0, "Starting cash must not be negative")
	startingCash = amount
end

function Module:GetBalance(player: Player): number
	return balances[player] or 0
end

function Module:Add(player: Player, amount: number)
	assert(amount >= 0, "Add takes a non-negative amount; spend with TrySpend")
	local balance = balances[player]
	if balance == nil then
		return
	end
	setBalance(player, balance + math.floor(amount))
end

--[[
	Takes the amount from the player's wallet when they can afford it.
	Returns whether it did; a failed spend changes nothing.
]]
function Module:TrySpend(player: Player, amount: number): boolean
	assert(amount >= 0, "TrySpend takes a non-negative amount")
	local balance = balances[player]
	if balance == nil or balance < amount then
		return false
	end
	setBalance(player, balance - amount)
	return true
end

function Module:Transfer(from: Player, to: Player, amount: number): (boolean, string?)
	if from == to then
		return false, "SamePlayer"
	end
	if balances[to] == nil then
		return false, "UnknownPlayer"
	end
	if not Module:TrySpend(from, amount) then
		return false, "NotEnoughCash"
	end
	Module:Add(to, amount)
	return true, nil
end

--[[
	Shares the total equally between the players, rounded down to whole
	dollars. The few dollars left over go one each to the first players.
]]
function Module:SplitEvenly(total: number, players: { Player })
	if #players == 0 then
		return
	end

	local whole = math.floor(total)
	local share = whole // #players
	local remainder = whole % #players
	for index, player in players do
		Module:Add(player, share + if index <= remainder then 1 else 0)
	end
end

--[[
	Starts every wallet over at starting cash, for a new run. Wallets of
	players who left are forgotten.
]]
function Module:ResetAll()
	table.clear(leftBalances)
	for player in balances do
		setBalance(player, startingCash)
	end
end

--[[
	Opens the player's wallet: at the balance they left with earlier in this
	run, or at starting cash. Players get one when they join; a wallet
	already open is left as it is. Every other method ignores a player whose
	wallet isn't open.
]]
function Module:OpenWallet(player: Player)
	if balances[player] ~= nil then
		return
	end
	setBalance(player, leftBalances[player.UserId] or startingCash)
	leftBalances[player.UserId] = nil
end

--[[
	Closes the player's wallet, keeping its balance for if they rejoin before
	the run resets.
]]
function Module:CloseWallet(player: Player)
	leftBalances[player.UserId] = balances[player]
	balances[player] = nil
	lastTransferAt[player] = nil
end

local function onTransfer(player: Player, targetUserId: unknown, amount: unknown)
	local now = os.clock()
	local lastTransfer = lastTransferAt[player]
	if lastTransfer and now - lastTransfer < TRANSFER_COOLDOWN then
		return
	end
	lastTransferAt[player] = now

	if typeof(targetUserId) ~= "number" or typeof(amount) ~= "number" then
		return
	end
	-- The floor check rejects fractions and NaN; the balance check rejects infinity.
	if amount ~= math.floor(amount) or amount < 1 or amount > Module:GetBalance(player) then
		return
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		return
	end
	Module:Transfer(player, target, amount)
end

function Module:Init()
	Players.PlayerAdded:Connect(function(player)
		Module:OpenWallet(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		Module:CloseWallet(player)
	end)
	WalletNetwork.Transfer.OnServerEvent:Connect(onTransfer)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		Module:OpenWallet(player)
	end
end

return Module
