--!strict

const EnemyCatalog = require("@game/ServerScriptService/Modules/Data/EnemyCatalog")

const EnemyServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/EnemySystem/SystemPackage/EnemyServerService"
)

const LevelServerService = require("../SystemPackage/LevelServerService")

-- The player who lands the killing blow earns the enemy's XP.

local Module = {}

function Module:Init()
	EnemyServerService.Died:Connect(function(_model, enemyId, killer)
		local info = EnemyCatalog.Enemies[enemyId]
		if killer and info then
			LevelServerService:AddXp(killer, info.Xp)
		end
	end)
end

return Module
