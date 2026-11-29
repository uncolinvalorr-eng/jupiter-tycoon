--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const SkillTree = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/SkillTree"
)

-- A fixture tree: one branch of A then B, and one branch of C alone.
const TREE = {
	{
		Skills = {
			{ Id = "A", Stat = "Damage", PerRank = 0.05, MaxRank = 2 },
			{ Id = "B", Stat = "Damage", PerRank = 0.1, MaxRank = 1 },
		},
	},
	{
		Skills = {
			{ Id = "C", Stat = "MaxHealth", PerRank = 0.1, MaxRank = 3 },
		},
	},
}

describe("SkillTree", function()
	it.each({
		{
			Case = "a skill the tree doesn't have",
			Skill = "Z",
			A = 0,
			Points = 1,
			Refusal = "UnknownSkill",
		},
		{ Case = "a maxed skill", Skill = "A", A = 2, Points = 1, Refusal = "Maxed" },
		{
			Case = "a skill whose skill above has no rank",
			Skill = "B",
			A = 0,
			Points = 1,
			Refusal = "Locked",
		},
		{ Case = "no points left", Skill = "A", A = 0, Points = 0, Refusal = "NoPoints" },
	})("refuses a point for $Case", function(row)
		local allocations = { A = row.A }

		local canSpend, refusal = SkillTree.canSpend(TREE, allocations, row.Skill, row.Points)

		expect(canSpend).toBe(false)
		expect(refusal).toBe(row.Refusal)
	end)

	it("takes a point once the skill above it has a rank", function()
		local canSpend, refusal = SkillTree.canSpend(TREE, { A = 1 }, "B", 1)

		expect(canSpend).toBe(true)
		expect(refusal).toBeNil()
	end)

	it("adds up every spent rank per stat", function()
		local bonuses = SkillTree.bonuses(TREE, { A = 2, B = 1, C = 1 })

		-- Damage: 2 * 0.05 + 0.1; max health: 0.1.
		expect(bonuses.Damage).toBeCloseTo(0.2)
		expect(bonuses.MaxHealth).toBeCloseTo(0.1)
	end)
end)
