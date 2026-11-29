--!strict

const Players = game:GetService("Players")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const LevelCurve = require("./LevelCurve")
const LevelNetwork = require("./LevelNetwork")
const LevelSharedService = require("./LevelSharedService")
const LevelTypes = require("./LevelTypes")
const SkillTree = require("./SkillTree")

-- Skill ids are short names; anything longer is junk from a client.
const MAX_SKILL_ID_LENGTH = 64

type Allocations = LevelTypes.Allocations
type Tuning = LevelTypes.Tuning

type Progress = {
	Level: number,
	Xp: number,
	Points: number,
	Allocations: Allocations,
}

local Module = setmetatable({}, LevelSharedService)

-- Fires with the player and their new level, once per level gained.
Module.LeveledUp = Signal.new() :: Signal.Signal<Player, number>
-- Fires with the player when what their skills add to their stats changes.
Module.BonusesChanged = Signal.new() :: Signal.Signal<Player>

local tuning: Tuning? = nil
local progress: { [Player]: Progress? } = {}

local function getTuning(): Tuning
	assert(tuning, "LevelServerService needs SetTuning first")
	return tuning
end

local function publish(player: Player, state: Progress)
	player:SetAttribute(LevelSharedService.LevelAttribute, state.Level)
	player:SetAttribute(LevelSharedService.XpAttribute, state.Xp)
	player:SetAttribute(
		LevelSharedService.XpToNextAttribute,
		LevelCurve.xpToNext(state.Level, getTuning())
	)
	player:SetAttribute(LevelSharedService.PointsAttribute, state.Points)
	player:SetAttribute(
		LevelSharedService.SkillsAttribute,
		LevelSharedService.encodeAllocations(state.Allocations)
	)
end

local function freshProgress(): Progress
	return { Level = 1, Xp = 0, Points = 0, Allocations = {} }
end

function Module:SetTuning(newTuning: Tuning)
	tuning = newTuning
end

--[[
	Starts tracking the player at level 1. Players get this when they join;
	a player already tracked is left as they are. Every other method ignores
	a player who isn't tracked.
]]
function Module:OpenProgress(player: Player)
	if progress[player] then
		return
	end
	local state = freshProgress()
	progress[player] = state
	publish(player, state)
end

function Module:CloseProgress(player: Player)
	progress[player] = nil
end

--[[
	Gives the player XP. Each level gained adds a skill point.
]]
function Module:AddXp(player: Player, amount: number)
	local state = progress[player]
	if not state or amount <= 0 then
		return
	end

	local levelBefore = state.Level
	state.Level, state.Xp = LevelCurve.addXp(state.Level, state.Xp, math.floor(amount), getTuning())
	state.Points += state.Level - levelBefore
	publish(player, state)

	for level = levelBefore + 1, state.Level do
		Module.LeveledUp:Fire(player, level)
	end
end

--[[
	Puts one of the player's points into a skill of their tree. Fails without
	changing anything when the player has no tree yet, or the skill can't take
	a point (see SkillTree.canSpend).
]]
function Module:TrySpend(player: Player, skillId: string): (boolean, string?)
	local state = progress[player]
	local tree = LevelSharedService:GetTree(player)
	if not state or not tree then
		return false, "NoTree"
	end

	local canSpend, refusal = SkillTree.canSpend(tree, state.Allocations, skillId, state.Points)
	if not canSpend then
		return false, refusal
	end

	state.Points -= 1
	state.Allocations[skillId] = (state.Allocations[skillId] or 0) + 1
	publish(player, state)
	Module.BonusesChanged:Fire(player)
	return true, nil
end

--[[
	Starts everyone over at level 1 with no skills, for a new run.
]]
function Module:ResetAll()
	for player in progress do
		local state = freshProgress()
		progress[player] = state
		publish(player, state)
		Module.BonusesChanged:Fire(player)
	end
end

local function onSpendPoint(player: Player, skillId: unknown)
	if typeof(skillId) ~= "string" or #skillId > MAX_SKILL_ID_LENGTH then
		return
	end
	Module:TrySpend(player, skillId)
end

function Module:Init()
	Players.PlayerAdded:Connect(function(player)
		Module:OpenProgress(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		Module:CloseProgress(player)
	end)
	LevelNetwork.SpendPoint.OnServerEvent:Connect(onSpendPoint)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		Module:OpenProgress(player)
	end
end

return Module
