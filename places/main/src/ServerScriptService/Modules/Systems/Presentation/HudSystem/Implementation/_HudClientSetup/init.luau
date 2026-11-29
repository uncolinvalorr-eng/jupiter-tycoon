--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create
const show = Vide.show

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const ClassClientService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassClientService"
)

const HudClientService = require("../SystemPackage/HudClientService")
const Screen = require("../SystemPackage/Screen")

const AmmoPanel = require("./Views/AmmoPanel")
const ClassPicker = require("./Views/ClassPicker")
const StatusPanel = require("./Views/StatusPanel")
const Theme = require("./Views/Theme")
const WavePanel = require("./Views/WavePanel")

const GameState = require("@self/_GameState")

-- Connects the HUD views to the game's live state.

local Module = {}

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

local function pickerScale(): number
	local usable = Screen.usableSize()
	local margin = Theme.ScreenMargin * 2
	return math.min(
		1,
		(usable.X - margin) / ClassPicker.Size.X,
		(usable.Y - margin) / ClassPicker.Size.Y
	)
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
			IsTouchLayout = Screen.isTouchLayout,
		}),
		AmmoPanel.new({
			Weapon = GameState.Weapon,
			IsTouchLayout = Screen.isTouchLayout,
		}),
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
				Scale = pickerScale,
				OnPick = function(classId)
					ClassClientService:RequestClass(classId)
				end,
			})
		end),
	})
end

function Module:Start()
	GameState.connect()
	HudClientService:Mount(hud)
end

return Module
