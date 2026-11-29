--!strict

const Players = game:GetService("Players")

const WaveSharedService = require("../SystemPackage/WaveSharedService")

-- Players who die during a wave sit out until it ends, so a wipe leaves the
-- lane undefended. Outside a wave they respawn after a short delay.
const RESPAWN_DELAY = 3

local Module = {}

local watched: { [Player]: true? } = {}

local function respawnAsync(player: Player)
	while WaveSharedService:GetPhase() == "Wave" do
		WaveSharedService.State:GetAttributeChangedSignal("Phase"):Wait()
	end
	task.wait(RESPAWN_DELAY)
	if player.Parent then
		player:LoadCharacterAsync()
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Once(function()
		respawnAsync(player)
	end)
end

-- Players can join, and spawn, before the loader starts, so this also picks up
-- a character that already exists.
local function onPlayerAdded(player: Player)
	if watched[player] then
		return
	end
	watched[player] = true

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	local character = player.Character
	if character then
		task.spawn(onCharacterAdded, player, character)
	else
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end

function Module:Init()
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		watched[player] = nil
	end)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
