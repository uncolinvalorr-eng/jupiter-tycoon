--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const afterEach = JestGlobals.afterEach
const beforeAll = JestGlobals.beforeAll
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const WalletServerService = require(
	"@game/ServerScriptService/Modules/Systems/Economy/WalletSystem/SystemPackage/WalletServerService"
)

const STARTING_CASH = 50

local openPlayers: { Player } = {}
local nextUserId = 1

-- Player instances can't be made in edit mode. The wallet only reads a
-- player's UserId and sets an attribute on it, so a table stands in.
local function openPlayer(): Player
	local fake = {
		UserId = nextUserId,
		SetAttribute = function(_self: any, _name: string, _value: any) end,
	}
	nextUserId += 1
	local player = (fake :: any) :: Player
	WalletServerService:OpenWallet(player)
	table.insert(openPlayers, player)
	return player
end

describe("WalletServerService", function()
	beforeAll(function()
		WalletServerService:SetStartingCash(STARTING_CASH)
	end)

	afterEach(function()
		for _, player in openPlayers do
			WalletServerService:CloseWallet(player)
		end
		table.clear(openPlayers)
		WalletServerService:ResetAll()
	end)

	it("splits a payout evenly, giving the leftover dollars to the first players", function()
		local first = openPlayer()
		local second = openPlayer()
		local third = openPlayer()

		WalletServerService:SplitEvenly(100, { first, second, third })

		expect(WalletServerService:GetBalance(first)).toBe(STARTING_CASH + 34)
		expect(WalletServerService:GetBalance(second)).toBe(STARTING_CASH + 33)
		expect(WalletServerService:GetBalance(third)).toBe(STARTING_CASH + 33)
	end)

	it("refuses a spend the player can't afford and leaves their cash alone", function()
		local player = openPlayer()

		local spent = WalletServerService:TrySpend(player, STARTING_CASH + 1)

		expect(spent).toBe(false)
		expect(WalletServerService:GetBalance(player)).toBe(STARTING_CASH)
	end)
end)
