--!strict

const Players = game:GetService("Players")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const ClassNetwork = require("./ClassNetwork")
const ClassSharedService = require("./ClassSharedService")
const DutyDealer = require("./DutyDealer")

local Module = setmetatable({}, ClassSharedService)

-- Fires with the player and their new class.
Module.ClassChanged = Signal.new() :: Signal.Signal<Player, string>
-- Fires after any duty changes holder.
Module.DutiesChanged = Signal.new() :: Signal.Signal<>

-- Players in join order. When rebalancing duties, ties go to the earliest joiner.
local roster: { Player } = {}
local holders: { [string]: Player } = {}
local random = Random.new()

local function redeal()
	local members: { DutyDealer.Member<Player> } = {}
	for _, player in roster do
		local className = ClassSharedService:GetClass(player)
		if className then
			table.insert(members, { Key = player, Class = className })
		end
	end

	local previous: { [string]: Player } = {}
	for duty, holder in holders do
		if ClassSharedService:GetClass(holder) ~= duty then
			previous[duty] = holder
		end
	end

	holders = DutyDealer.deal(ClassSharedService:GetClasses(), members, previous, random)

	local dutiesByPlayer: { [Player]: { string } } = {}
	for _, className in ClassSharedService:GetClasses() do
		local holder = holders[className]
		if holder then
			dutiesByPlayer[holder] = dutiesByPlayer[holder] or {}
			table.insert(dutiesByPlayer[holder], className)
		end
	end
	for _, player in roster do
		player:SetAttribute(
			ClassSharedService.DutiesAttribute,
			table.concat(dutiesByPlayer[player] or {}, ",")
		)
	end

	Module.DutiesChanged:Fire()
end

--[[
	Gives the player a class. Fails without changing anything when the class
	is unknown or taken, or the player already has one: a class stays with
	its player until they leave.
]]
function Module:AssignClass(player: Player, className: string): (boolean, string?)
	if not table.find(ClassSharedService:GetClasses(), className) then
		return false, "UnknownClass"
	end
	if ClassSharedService:GetClass(player) then
		return false, "AlreadyChosen"
	end
	if ClassSharedService:GetPlayerWithClass(className) then
		return false, "Taken"
	end

	player:SetAttribute(ClassSharedService.ClassAttribute, className)
	redeal()
	Module.ClassChanged:Fire(player, className)
	return true, nil
end

function Module:GetDutyHolder(duty: string): Player?
	return holders[duty]
end

local function onPlayerAdded(player: Player)
	if table.find(roster, player) then
		return
	end
	table.insert(roster, player)
end

local function onPlayerRemoving(player: Player)
	local index = table.find(roster, player)
	if index then
		table.remove(roster, index)
	end
	redeal()
end

local function onSelectClass(player: Player, className: unknown)
	if typeof(className) ~= "string" then
		return
	end
	Module:AssignClass(player, className)
end

function Module:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	ClassNetwork.SelectClass.OnServerEvent:Connect(onSelectClass)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
