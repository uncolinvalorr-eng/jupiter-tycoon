--!strict

const Players = game:GetService("Players")

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const ClassServerService = require("../SystemPackage/ClassServerService")
const ClassSharedService = require("../SystemPackage/ClassSharedService")

-- Gives each character its class's health and speed.

local Module = {}

local function applyClass(player: Player)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local className = ClassSharedService:GetClass(player)
	local info = if className then ClassCatalog.get(className) else nil
	if not humanoid or not info then
		return
	end

	humanoid.MaxHealth = info.MaxHealth
	humanoid.Health = info.MaxHealth
	humanoid.WalkSpeed = info.WalkSpeed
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
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
