--!strict

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)
const EnemyServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/EnemySystem/SystemPackage/EnemyServerService"
)
const MapServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/MapSystem/SystemPackage/MapServerService"
)

const WaveServerService = require("../SystemPackage/WaveServerService")

-- Waves spawn enemies, and enemies that reach the end of the path attack the core.

local Module = {}

function Module:Init()
	WaveServerService:SetEnemyHooks({
		Spawn = function(enemyId, healthMultiplier)
			EnemyServerService:Spawn(enemyId, healthMultiplier)
		end,
		GetCount = function()
			return EnemyServerService:GetCount()
		end,
		ClearAll = function()
			EnemyServerService:ClearAll()
		end,
	})

	EnemyServerService:SetGoalAttackHandler(function(_enemy, damage)
		WaveServerService:DamageCore(damage)
		EffectsServerService:Play("CoreHit", MapServerService:GetMap().Core.CFrame)
	end)
end

return Module
