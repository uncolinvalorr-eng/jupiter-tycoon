--!strict

const ContextActionService = game:GetService("ContextActionService")
const Players = game:GetService("Players")

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create
const show = Vide.show
const source = Vide.source

const AbilityCatalog = require("@game/ServerScriptService/Modules/Data/AbilityCatalog")
const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const SkillTreeCatalog = require("@game/ServerScriptService/Modules/Data/SkillTreeCatalog")

const ClassClientService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassClientService"
)
const LevelClientService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelClientService"
)
const SkillTree = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/SkillTree"
)

const HudClientService = require("../SystemPackage/HudClientService")
const Screen = require("../SystemPackage/Screen")

const AbilityCard = require("./Views/AbilityCard")
const AmmoPanel = require("./Views/AmmoPanel")
const ClassPicker = require("./Views/ClassPicker")
const SkillTreePanel = require("./Views/SkillTreePanel")
const SkillsButton = require("./Views/SkillsButton")
const StatusPanel = require("./Views/StatusPanel")
const Theme = require("./Views/Theme")
const WavePanel = require("./Views/WavePanel")

const GameState = require("@self/_GameState")

const TOGGLE_SKILLS_ACTION = "ToggleSkills"

-- Connects the HUD views to the game's live state.

local Module = {}

local isSkillTreeOpen = source(false)

local function classOptions(): { ClassPicker.ClassOption }
	local options = {}
	for _, classId in ClassCatalog.Order do
		local info = ClassCatalog.Classes[classId]
		table.insert(options, {
			Id = classId,
			DisplayName = info.DisplayName,
			Description = info.Description,
			Color = info.Color,
			MaxHealth = info.MaxHealth,
			WalkSpeed = info.WalkSpeed,
		})
	end
	return options
end

local function formatPercent(fraction: number): string
	return `{string.format("%g", fraction * 100)}%`
end

local function branchViews(className: string): { SkillTreePanel.BranchView }
	local views: { SkillTreePanel.BranchView } = {}
	local branches = SkillTreeCatalog.Trees[className]
	if not branches then
		return views
	end
	for _, branch in branches do
		local skills: { SkillTreePanel.SkillView } = {}
		for _, skill in branch.Skills do
			local label = SkillTreeCatalog.StatLabels[skill.Stat]
			table.insert(skills, {
				Id = skill.Id,
				DisplayName = skill.DisplayName,
				Description = `+{formatPercent(skill.PerRank)} {label} per rank`,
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
	return views
end

-- Mirrors the server's rule, so a skill shows as available exactly when the
-- server would accept a point in it.
local function getRefusal(skillId: string): SkillTreePanel.Refusal?
	local tree = LevelClientService:GetTree(Players.LocalPlayer)
	if not tree then
		return "Locked"
	end
	local canSpend, refusal =
		SkillTree.canSpend(tree, GameState.SkillRanks(), skillId, GameState.SkillPoints())
	if canSpend then
		return nil
	end
	return if refusal == "Maxed" or refusal == "NoPoints" then refusal else "Locked"
end

-- How far a panel of this size must shrink to fit the screen; 1 is full size.
local function fitScale(size: Vector2): () -> number
	return function()
		local usable = Screen.usableSize()
		local margin = Theme.ScreenMargin * 2
		return math.min(1, (usable.X - margin) / size.X, (usable.Y - margin) / size.Y)
	end
end

local function skillTree(className: string): Frame
	local info = ClassCatalog.get(className)
	return SkillTreePanel.new({
		ClassName = if info then info.DisplayName else className,
		ClassColor = if info then info.Color else Theme.Accent,
		Branches = branchViews(className),
		Ranks = GameState.SkillRanks,
		Points = GameState.SkillPoints,
		GetRefusal = getRefusal,
		Scale = fitScale(SkillTreePanel.Size),
		OnSpend = function(skillId)
			LevelClientService:RequestSpend(skillId)
		end,
		OnClose = function()
			isSkillTreeOpen(false)
		end,
	})
end

local function hud(): ScreenGui
	return create("ScreenGui")({
		Name = "Hud",

		create("UIScale")({
			Scale = Screen.uiScale,
		}),

		WavePanel.new({
			IsCompact = Screen.isTouchLayout,
			Wave = GameState.Wave,
			Phase = GameState.Phase,
			Boss = GameState.Boss,
			EnemiesLeft = GameState.EnemiesLeft,
			HasWon = GameState.HasWon,
			SecondsLeft = function()
				local endsAt = GameState.PhaseEndsAt()
				return if endsAt > 0 then endsAt - GameState.ServerTime() else nil
			end,
			CoreHealth = GameState.CoreHealth,
			CoreMaxHealth = GameState.CoreMaxHealth,
		}),
		StatusPanel.new({
			Cash = GameState.Cash,
			Class = function()
				local className = GameState.ClassName()
				local info = if className then ClassCatalog.get(className) else nil
				return if info then { Name = info.DisplayName, Color = info.Color } else nil
			end,
			Duties = GameState.Duties,
			Level = GameState.Level,
			Xp = GameState.Xp,
			XpToNext = GameState.XpToNext,
			IsTouchLayout = Screen.isTouchLayout,
		}),
		AmmoPanel.new({
			Weapon = GameState.Weapon,
			IsTouchLayout = Screen.isTouchLayout,
		}),
		AbilityCard.new({
			Ability = function()
				local className = GameState.ClassName()
				local ability = if className then AbilityCatalog.ByClass[className] else nil
				local info = if className then ClassCatalog.get(className) else nil
				return if ability and info
					then { Name = ability.DisplayName, Color = info.Color }
					else nil
			end,
			SecondsLeft = function()
				return math.max(0, GameState.AbilityReadyAt() - GameState.ServerTime())
			end,
			IsTouchLayout = Screen.isTouchLayout,
		}),
		-- Skills come with a class, so the button waits for one.
		show(GameState.ClassName, function()
			return SkillsButton.new({
				Points = GameState.SkillPoints,
				IsTouchLayout = Screen.isTouchLayout,
				OnActivated = function()
					isSkillTreeOpen(not isSkillTreeOpen())
				end,
			})
		end),
		show(function()
			return if isSkillTreeOpen() then GameState.ClassName() else nil
		end, function(className)
			return skillTree(className())
		end),
		-- With every class taken there is nothing to pick, so the picker steps
		-- aside instead of covering the screen. Max players should be 4.
		show(function()
			local owners = GameState.ClassOwners()
			local hasFreeClass = false
			for _, classId in ClassCatalog.Order do
				if owners[classId] == nil then
					hasFreeClass = true
				end
			end
			return GameState.ClassName() == nil and hasFreeClass
		end, function()
			return ClassPicker.new({
				Classes = classOptions(),
				Owners = GameState.ClassOwners,
				Scale = fitScale(ClassPicker.Size),
				OnPick = function(classId)
					ClassClientService:RequestClass(classId)
				end,
			})
		end),
	})
end

local function onToggleSkills(
	_actionName: string,
	inputState: Enum.UserInputState
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin and GameState.ClassName() then
		isSkillTreeOpen(not isSkillTreeOpen())
	end
	return Enum.ContextActionResult.Pass
end

function Module:Start()
	GameState.connect()
	HudClientService:Mount(hud)
	ContextActionService:BindAction(
		TOGGLE_SKILLS_ACTION,
		onToggleSkills,
		false,
		Enum.KeyCode.K,
		Enum.KeyCode.ButtonY
	)
end

return Module
