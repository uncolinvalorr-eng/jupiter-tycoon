--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const effect = Vide.effect
const source = Vide.source

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const SkillTreeCatalog = require("@game/ServerScriptService/Modules/Data/SkillTreeCatalog")
const SkillTreePanel = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/SkillTreePanel"
)

type StoryProps = {
	controls: {
		-- Vanguard, Medic, Miner, or Engineer. Read once when the story
		-- mounts, so reload the story after changing it.
		Class: () -> string,
		Points: () -> number,
		-- Ranks already in the first skill of every branch, 0 to 3.
		StartingRanks: () -> number,
		-- 1 is full size; lower values show how it shrinks on a phone.
		Scale: () -> number,
	},
}

local function story(props: StoryProps)
	local controls = props.controls
	local className = controls.Class()
	local branches = SkillTreeCatalog.Trees[className]
		or SkillTreeCatalog.Trees[ClassCatalog.Order[1]]
	local info = ClassCatalog.get(className) or ClassCatalog.Classes[ClassCatalog.Order[1]]

	local views = {}
	for _, branch in branches do
		local skills = {}
		for _, skill in branch.Skills do
			table.insert(skills, {
				Id = skill.Id,
				DisplayName = skill.DisplayName,
				Description = `+{skill.PerRank * 100}% {SkillTreeCatalog.StatLabels[skill.Stat]} per rank`,
				MaxRank = skill.MaxRank,
			})
		end
		table.insert(views, {
			DisplayName = branch.DisplayName,
			Skills = skills,
			Subclass = {
				DisplayName = branch.Subclass.DisplayName,
				Description = branch.Subclass.Description,
				RequiredLevel = branch.Subclass.RequiredLevel,
			},
		})
	end

	-- Points and ranks have two writers, the controls and clicks in the
	-- story, so each lives in a story source the controls copy into.
	local ranks = source({} :: { [string]: number })
	local points = source(0)
	effect(function()
		local starting: { [string]: number } = {}
		for _, branch in branches do
			starting[branch.Skills[1].Id] = math.clamp(math.floor(controls.StartingRanks()), 0, 3)
		end
		ranks(starting)
	end)
	effect(function()
		points(math.max(0, math.floor(controls.Points())))
	end)

	local function findSkill(skillId: string): (SkillTreeCatalog.Skill?, SkillTreeCatalog.Skill?)
		for _, branch in branches do
			for index, skill in branch.Skills do
				if skill.Id == skillId then
					return skill, branch.Skills[index - 1]
				end
			end
		end
		return nil, nil
	end

	local function getRefusal(skillId: string): SkillTreePanel.Refusal?
		local skill, previous = findSkill(skillId)
		local current = ranks()
		if not skill or (current[skillId] or 0) >= skill.MaxRank then
			return "Maxed"
		end
		if previous and (current[previous.Id] or 0) < 1 then
			return "Locked"
		end
		return if points() < 1 then "NoPoints" else nil
	end

	return SkillTreePanel.new({
		ClassName = info.DisplayName,
		ClassColor = info.Color,
		Branches = views,
		Ranks = ranks,
		Points = points,
		GetRefusal = getRefusal,
		Scale = controls.Scale,
		OnSpend = function(skillId)
			local nextRanks = table.clone(ranks())
			nextRanks[skillId] = (nextRanks[skillId] or 0) + 1
			ranks(nextRanks)
			points(points() - 1)
		end,
		OnClose = function()
			print("Close the skill tree")
		end,
	})
end

return {
	summary = "A class's three skill branches, each ending in a locked subclass.",
	vide = Vide,
	controls = {
		Class = "Vanguard",
		Points = 3,
		StartingRanks = 1,
		Scale = 1,
	},
	story = story,
}
