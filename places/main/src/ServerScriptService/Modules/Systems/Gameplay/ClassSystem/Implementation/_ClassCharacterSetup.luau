--!strict

const Players = game:GetService("Players")

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const LevelServerService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelServerService"
)
const LevelSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelSharedService"
)

const ClassServerService = require("../SystemPackage/ClassServerService")
const ClassSharedService = require("../SystemPackage/ClassSharedService")

-- Gives each character its class's health and speed, raised by the player's skills.

local Module = {}

local function applyClass(player: Player)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local className = ClassSharedService:GetClass(player)
	local info = if className then ClassCatalog.get(className) else nil
	if not humanoid or not info then
		return
	end

	local maxHealth = info.MaxHealth * (1 + LevelSharedService:GetBonus(player, "MaxHealth"))
	-- Keeps the same share of health when a skill raises the maximum mid-fight.
	local healthShare = if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth * healthShare
	humanoid.WalkSpeed = info.WalkSpeed * (1 + LevelSharedService:GetBonus(player, "WalkSpeed"))
end

local watched: { [Player]: true? } = {}

local function onPlayerAdded(player: Player)
	-- Init connects PlayerAdded and Start walks existing players, so a player
	-- who joins in between reaches here twice.
	if watched[player] then
		return
	end
	watched[player] = true
	player.CharacterAdded:Connect(function()
		applyClass(player)
	end)
end

function Module:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		watched[player] = nil
	end)
	ClassServerService.ClassChanged:Connect(applyClass)
	LevelServerService.BonusesChanged:Connect(applyClass)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
