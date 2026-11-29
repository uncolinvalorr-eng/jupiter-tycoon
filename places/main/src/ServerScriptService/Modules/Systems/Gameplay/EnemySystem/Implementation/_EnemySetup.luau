--!strict

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")
const EnemyCatalog = require("@game/ServerScriptService/Modules/Data/EnemyCatalog")
const Placeholders = require("@game/ServerScriptService/Modules/Utilities/Placeholders")

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)
const MapServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/MapSystem/SystemPackage/MapServerService"
)

const EnemyServerService = require("../SystemPackage/EnemyServerService")

local Module = {}

local function buildEnemy(enemyId: string): Model
	local asset = ContentLibrary.find("Enemies", { enemyId })
	if asset and asset:IsA("Model") then
		return asset:Clone()
	end

	local info = EnemyCatalog.Enemies[enemyId]
	return Placeholders.enemy(info.Scale, info.Color)
end

local function rootPosition(model: Model): Vector3
	return model:GetPivot().Position
end

function Module:Init()
	local configs = {}
	for enemyId, info in EnemyCatalog.Enemies do
		configs[enemyId] = {
			MaxHealth = info.MaxHealth,
			WalkSpeed = info.WalkSpeed,
			PlayerDamage = info.PlayerDamage,
			CoreDamage = info.CoreDamage,
			AttackInterval = info.AttackInterval,
			AttackRange = info.AttackRange,
			AggroRange = info.AggroRange,
		}
	end
	EnemyServerService:SetConfigs(configs)
	EnemyServerService:SetModelBuilder(buildEnemy)

	EnemyServerService.Spawned:Connect(function(model)
		EffectsServerService:Play("EnemySpawn", CFrame.new(rootPosition(model)))
	end)
	EnemyServerService.Died:Connect(function(model)
		EffectsServerService:Play("EnemyDeath", CFrame.new(rootPosition(model)))
	end)
	EnemyServerService.HitPlayer:Connect(function(_enemy, character)
		EffectsServerService:Play("PlayerHit", CFrame.new(rootPosition(character)))
	end)
end

function Module:Start()
	local map = MapServerService:GetMap()
	EnemyServerService:SetSpawnArea(map.Rift)
	EnemyServerService:SetGoal(map.Core)
end

return Module
