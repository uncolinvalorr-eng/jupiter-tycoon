--!strict

const LevelSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelSharedService"
)

const CombatSharedService = require("../SystemPackage/CombatSharedService")

-- Skills scale weapons. This runs on both realms: the server enforces the
-- numbers, and the client paces its shots to match.

local Module = {}

function Module:Init()
	CombatSharedService:SetModifierProvider(function(player)
		local bonuses = LevelSharedService:GetBonuses(player)
		return {
			Damage = 1 + (bonuses.Damage or 0),
			FireRate = 1 + (bonuses.FireRate or 0),
			ReloadSpeed = 1 + (bonuses.ReloadSpeed or 0),
			MagazineSize = 1 + (bonuses.MagazineSize or 0),
		}
	end)
end

return Module
