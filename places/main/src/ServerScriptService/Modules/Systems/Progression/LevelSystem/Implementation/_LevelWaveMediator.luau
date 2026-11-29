--!strict

const Players = game:GetService("Players")

const LevelTuning = require("@game/ServerScriptService/Modules/Data/LevelTuning")

const WaveServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveServerService"
)

const LevelServerService = require("../SystemPackage/LevelServerService")

-- Every player earns XP when a wave is cleared, so support roles level too.
-- Levels last one run: a lost run starts everyone over at level 1.

local Module = {}

function Module:Init()
	WaveServerService.WaveCleared:Connect(function(wave)
		local xp = LevelTuning.WaveXpBase + LevelTuning.WaveXpPerWave * (wave - 1)
		for _, player in Players:GetPlayers() do
			LevelServerService:AddXp(player, xp)
		end
	end)
	WaveServerService.RunReset:Connect(function()
		LevelServerService:ResetAll()
	end)
end

return Module
