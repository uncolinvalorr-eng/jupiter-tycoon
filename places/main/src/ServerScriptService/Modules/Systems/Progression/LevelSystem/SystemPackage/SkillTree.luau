--!strict

const LevelTypes = require("./LevelTypes")

type Allocations = LevelTypes.Allocations
type Bonuses = LevelTypes.Bonuses
type Skill = LevelTypes.Skill
type SpendRefusal = LevelTypes.SpendRefusal
type Tree = LevelTypes.Tree

local Module = {}

--[[
	Finds a skill in the tree. Also returns the skill before it in its
	branch, or nil when it's the first.
]]
function Module.find(tree: Tree, skillId: string): (Skill?, Skill?)
	for _, branch in tree do
		for index, skill in branch.Skills do
			if skill.Id == skillId then
				return skill, branch.Skills[index - 1]
			end
		end
	end
	return nil, nil
end

--[[
	Whether one more rank can go into a skill: the player has a point, the
	skill isn't maxed, and the skill before it in its branch has a rank.
	Returns why not when it can't.
]]
function Module.canSpend(
	tree: Tree,
	allocations: Allocations,
	skillId: string,
	points: number
): (boolean, SpendRefusal?)
	local skill, previous = Module.find(tree, skillId)
	if not skill then
		return false, "UnknownSkill"
	end
	if (allocations[skillId] or 0) >= skill.MaxRank then
		return false, "Maxed"
	end
	if previous and (allocations[previous.Id] or 0) < 1 then
		return false, "Locked"
	end
	if points < 1 then
		return false, "NoPoints"
	end
	return true, nil
end

--[[
	Adds up what every spent rank gives, per stat. Ranks in skills the tree
	doesn't have count for nothing.
]]
function Module.bonuses(tree: Tree, allocations: Allocations): Bonuses
	local totals: Bonuses = {}
	for _, branch in tree do
		for _, skill in branch.Skills do
			local ranks = math.min(allocations[skill.Id] or 0, skill.MaxRank)
			if ranks > 0 then
				totals[skill.Stat] = (totals[skill.Stat] or 0) + skill.PerRank * ranks
			end
		end
	end
	return totals
end

return Module
