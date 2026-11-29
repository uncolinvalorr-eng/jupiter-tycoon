--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const source = Vide.source

const AbilitySharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/AbilitySystem/SystemPackage/AbilitySharedService"
)
const ClassSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassSharedService"
)
const CombatSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/CombatSystem/SystemPackage/CombatSharedService"
)
const LevelSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelSharedService"
)
const WalletSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Economy/WalletSystem/SystemPackage/WalletSharedService"
)
const WaveSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveSharedService"
)

-- How often the countdown clock ticks, in ticks per second.
const CLOCK_RATE = 4

const AmmoPanel = require("../Views/AmmoPanel")

type WeaponView = AmmoPanel.WeaponView

-- The game state the HUD shows, as Vide sources that follow the server's attributes.
local Module = {}

Module.Cash = source(0)
Module.ClassName = source(nil :: string?)
Module.Duties = source({} :: { string })
-- The display name of the player holding each taken class.
Module.ClassOwners = source({} :: { [string]: string })
Module.Phase = source("Waiting")
Module.Wave = source(0)
Module.PhaseEndsAt = source(0)
Module.CoreHealth = source(0)
Module.CoreMaxHealth = source(0)
Module.EnemiesLeft = source(0)
Module.Boss = source("None")
Module.HasWon = source(false)
Module.ServerTime = source(0)
Module.Weapon = source(nil :: WeaponView?)
Module.Level = source(1)
Module.Xp = source(0)
Module.XpToNext = source(0)
Module.SkillPoints = source(0)
-- Ranks spent in each skill, keyed by skill id.
Module.SkillRanks = source({} :: { [string]: number })
-- The server time the player's ability is ready again.
Module.AbilityReadyAt = source(0)

local function refreshOwners()
	local owners: { [string]: string } = {}
	for _, player in Players:GetPlayers() do
		local className = ClassSharedService:GetClass(player)
		if className then
			owners[className] = player.DisplayName
		end
	end
	Module.ClassOwners(owners)
end

local function watchPlayer(player: Player)
	player:GetAttributeChangedSignal(ClassSharedService.ClassAttribute):Connect(refreshOwners)
	refreshOwners()
end

local function refreshLocalPlayer()
	local player = Players.LocalPlayer
	Module.Cash(WalletSharedService:GetCash(player))
	Module.ClassName(ClassSharedService:GetClass(player))
	Module.Duties(ClassSharedService:GetDuties(player))
	Module.Level(LevelSharedService:GetLevel(player))
	Module.Xp(LevelSharedService:GetXp(player))
	Module.XpToNext(LevelSharedService:GetXpToNext(player))
	Module.SkillPoints(LevelSharedService:GetPoints(player))
	Module.SkillRanks(LevelSharedService:GetAllocations(player))
	Module.AbilityReadyAt(AbilitySharedService:GetReadyAt(player))
end

local function refreshWave()
	Module.Phase(WaveSharedService:GetPhase())
	Module.Wave(WaveSharedService:GetWave())
	Module.PhaseEndsAt(WaveSharedService:GetPhaseEndsAt())
	Module.CoreHealth(WaveSharedService:GetCoreHealth())
	Module.CoreMaxHealth(WaveSharedService:GetCoreMaxHealth())
	Module.EnemiesLeft(WaveSharedService:GetEnemiesLeft())
	Module.Boss(WaveSharedService:GetBoss())
	Module.HasWon(WaveSharedService:HasWon())
end

local toolConnection: RBXScriptConnection? = nil
local watchedTool: Tool? = nil

local function watchTool(tool: Tool?)
	if toolConnection then
		toolConnection:Disconnect()
		toolConnection = nil
	end
	watchedTool = tool

	local weaponId = if tool then CombatSharedService:GetWeaponId(tool) else nil
	if not tool or not weaponId or not CombatSharedService:GetWeapon(weaponId) then
		Module.Weapon(nil)
		return
	end

	local function refresh()
		-- Skills can grow the magazine, so its size is read fresh each time.
		local config = CombatSharedService:GetEffectiveWeapon(Players.LocalPlayer, weaponId)
		if not config then
			return
		end
		local ammo = tool:GetAttribute(CombatSharedService.AmmoAttribute)
		Module.Weapon({
			Name = config.DisplayName,
			Ammo = if typeof(ammo) == "number" then ammo else 0,
			MagazineSize = config.MagazineSize,
			IsReloading = tool:GetAttribute(CombatSharedService.ReloadingAttribute) == true,
		})
	end
	toolConnection = tool.AttributeChanged:Connect(refresh)
	refresh()
end

local function onCharacterAdded(character: Model)
	watchTool(character:FindFirstChildOfClass("Tool"))
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			watchTool(child)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child == watchedTool then
			watchTool(nil)
		end
	end)
end

--[[
	Starts following the server's state. Call once, after every system's
	Init, since it reads the weapon configs a setup injects.
]]
function Module.connect()
	local player = Players.LocalPlayer
	player.AttributeChanged:Connect(refreshLocalPlayer)
	refreshLocalPlayer()

	WaveSharedService.State.AttributeChanged:Connect(refreshWave)
	refreshWave()

	Players.PlayerAdded:Connect(watchPlayer)
	-- The leaving player is still listed during PlayerRemoving.
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshOwners)
	end)
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end

	local lastTick = 0
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		local tick = math.floor(now * CLOCK_RATE)
		if tick ~= lastTick then
			lastTick = tick
			Module.ServerTime(now)
		end
	end)
end

return Module
