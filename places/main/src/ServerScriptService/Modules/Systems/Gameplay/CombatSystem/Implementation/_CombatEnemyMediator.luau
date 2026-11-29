--!strict

const EnemyServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/EnemySystem/SystemPackage/EnemyServerService"
)

const CombatServerService = require("../SystemPackage/CombatServerService")

local Module = {}

function Module:Init()
	CombatServerService:SetTargeting({
		Resolve = function(part)
			return EnemyServerService:FindEnemy(part)
		end,
		Damage = function(target, amount, attacker)
			EnemyServerService:Damage(target, amount, attacker)
		end,
	})
end

return Module
