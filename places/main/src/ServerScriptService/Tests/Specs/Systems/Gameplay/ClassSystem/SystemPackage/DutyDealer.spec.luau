--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const DutyDealer = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/DutyDealer"
)

const CLASSES = { "Vanguard", "Medic", "Miner", "Engineer" }

-- How many duties each member holds.
local function countDuties(holders: { [string]: string }): { [string]: number }
	local counts: { [string]: number } = {}
	for _, holder in holders do
		counts[holder] = (counts[holder] or 0) + 1
	end
	return counts
end

describe("DutyDealer", function()
	it("gives every member their own class's duty", function()
		local members = {
			{ Key = "Ava", Class = "Medic" },
			{ Key = "Ben", Class = "Miner" },
		}

		local holders = DutyDealer.deal(CLASSES, members, {}, Random.new(1))

		expect(holders.Medic).toBe("Ava")
		expect(holders.Miner).toBe("Ben")
	end)

	it("deals an empty class's duty to a member holding the fewest extra duties", function()
		local classes = { "A", "B", "C", "D", "E" }
		local members = {
			{ Key = "Ava", Class = "A" },
			{ Key = "Ben", Class = "B" },
			{ Key = "Cal", Class = "C" },
		}
		-- Ava already holds D, so E must go to Ben or Cal; the roll only picks between them.
		local holders = DutyDealer.deal(classes, members, { D = "Ava" }, Random.new(1))

		expect(holders.D).toBe("Ava")
		expect(holders.E).never.toBe("Ava")
	end)

	it("keeps a dealt duty with its holder while they stay", function()
		local members = {
			{ Key = "Ava", Class = "Vanguard" },
			{ Key = "Ben", Class = "Medic" },
		}
		local previous = { Miner = "Ava", Engineer = "Ben" }

		local holders = DutyDealer.deal(CLASSES, members, previous, Random.new(1))

		expect(holders.Miner).toBe("Ava")
		expect(holders.Engineer).toBe("Ben")
	end)

	it("rebalances when a new player claims a class the dealt duties came from", function()
		-- Ava played alone as Vanguard and held every duty; Ben joins and claims Medic.
		local members = {
			{ Key = "Ava", Class = "Vanguard" },
			{ Key = "Ben", Class = "Medic" },
		}
		local previous = { Medic = "Ava", Miner = "Ava", Engineer = "Ava" }

		local holders = DutyDealer.deal(CLASSES, members, previous, Random.new(1))

		expect(holders.Medic).toBe("Ben")
		expect(countDuties(holders)).toEqual({ Ava = 2, Ben = 2 })
	end)

	it("leaves every duty unheld when nobody has a class", function()
		local holders = DutyDealer.deal(CLASSES, {}, { Miner = "Ava" }, Random.new(1))

		expect(holders).toEqual({})
	end)
end)
