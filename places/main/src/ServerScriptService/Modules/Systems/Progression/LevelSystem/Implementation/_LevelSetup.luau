--!strict

const SkillTreeCatalog = require("@game/ServerScriptService/Modules/Data/SkillTreeCatalog")

const ClassSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassSharedService"
)

const LevelSharedService = require("../SystemPackage/LevelSharedService")
const LevelTypes = require("../SystemPackage/LevelTypes")

-- Each class has its own skill tree, keyed by class name.

local Module = {}

local function buildTrees(): { [string]: LevelTypes.Tree }
	local trees: { [string]: LevelTypes.Tree } = {}
	for className, branches in SkillTreeCatalog.Trees do
		local tree: LevelTypes.Tree = {}
		for _, branch in branches do
			local skills: { LevelTypes.Skill } = {}
			for _, skill in branch.Skills do
				table.insert(skills, {
					Id = skill.Id,
					Stat = skill.Stat :: string,
					PerRank = skill.PerRank,
					MaxRank = skill.MaxRank,
				})
			end
			table.insert(tree, { Skills = skills })
		end
		trees[className] = tree
	end
	return trees
end

function Module:Init()
	LevelSharedService:SetTrees(buildTrees())
	LevelSharedService:SetTreeResolver(function(player)
		return ClassSharedService:GetClass(player)
	end)
end

return Module
