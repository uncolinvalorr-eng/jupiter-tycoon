--!strict

const LevelTypes = require("./LevelTypes")
const SkillTree = require("./SkillTree")

type Allocations = LevelTypes.Allocations
type Bonuses = LevelTypes.Bonuses
type Tree = LevelTypes.Tree

-- The server writes these attributes on each Player, so every client can read them.
const LEVEL_ATTRIBUTE = "Level"
const XP_ATTRIBUTE = "Xp"
const XP_TO_NEXT_ATTRIBUTE = "XpToNext"
const POINTS_ATTRIBUTE = "SkillPoints"
const SKILLS_ATTRIBUTE = "Skills"

local Module = {}
Module.__index = Module

Module.LevelAttribute = LEVEL_ATTRIBUTE
Module.XpAttribute = XP_ATTRIBUTE
Module.XpToNextAttribute = XP_TO_NEXT_ATTRIBUTE
Module.PointsAttribute = POINTS_ATTRIBUTE
Module.SkillsAttribute = SKILLS_ATTRIBUTE

local trees: { [string]: Tree } = {}
local resolveTreeId: (player: Player) -> string? = function(_player)
	return nil
end

local function readNumber(player: Player, name: string, default: number): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

--[[
	Sets the skill trees, keyed by tree id. A setup calls this on both realms.
]]
function Module:SetTrees(newTrees: { [string]: Tree })
	trees = newTrees
end

--[[
	Sets which tree a player uses: a function returning its id, or nil while
	the player has none.
]]
function Module:SetTreeResolver(resolver: (player: Player) -> string?)
	resolveTreeId = resolver
end

function Module:GetTree(player: Player): Tree?
	local treeId = resolveTreeId(player)
	return if treeId then trees[treeId] else nil
end

function Module:GetLevel(player: Player): number
	return readNumber(player, LEVEL_ATTRIBUTE, 1)
end

function Module:GetXp(player: Player): number
	return readNumber(player, XP_ATTRIBUTE, 0)
end

--[[
	The XP the player needs to reach the next level, or 0 at the max level.
]]
function Module:GetXpToNext(player: Player): number
	return readNumber(player, XP_TO_NEXT_ATTRIBUTE, 0)
end

function Module:GetPoints(player: Player): number
	return readNumber(player, POINTS_ATTRIBUTE, 0)
end

--[[
	Writes allocations as text for an attribute, such as "HeavyRounds=2;Triage=1".
]]
function Module.encodeAllocations(allocations: Allocations): string
	local entries = {}
	for skillId, ranks in allocations do
		if ranks > 0 then
			table.insert(entries, `{skillId}={ranks}`)
		end
	end
	table.sort(entries)
	return table.concat(entries, ";")
end

function Module.decodeAllocations(text: string): Allocations
	local allocations: Allocations = {}
	for _, entry in string.split(text, ";") do
		local skillId, ranks = string.match(entry, "^(.+)=(%d+)$")
		if skillId and ranks then
			allocations[skillId] = tonumber(ranks) :: number
		end
	end
	return allocations
end

function Module:GetAllocations(player: Player): Allocations
	local value = player:GetAttribute(SKILLS_ATTRIBUTE)
	return if typeof(value) == "string" then Module.decodeAllocations(value) else {}
end

--[[
	What the player's spent skills add to each stat, as fractions keyed by
	stat. Empty before the player has a tree.
]]
function Module:GetBonuses(player: Player): Bonuses
	local tree = Module:GetTree(player)
	return if tree then SkillTree.bonuses(tree, Module:GetAllocations(player)) else {}
end

--[[
	What the player's skills add to one stat, as a fraction: 0.15 is +15%.
]]
function Module:GetBonus(player: Player, stat: string): number
	return Module:GetBonuses(player)[stat] or 0
end

return Module
