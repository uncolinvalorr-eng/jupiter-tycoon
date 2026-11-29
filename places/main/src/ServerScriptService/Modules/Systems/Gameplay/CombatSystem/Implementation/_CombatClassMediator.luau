--!strict

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const ClassServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassServerService"
)

const CombatServerService = require("../SystemPackage/CombatServerService")

-- Choosing a class hands the player that class's starter weapon.

local Module = {}

function Module:Init()
	ClassServerService.ClassChanged:Connect(function(player, className)
		local info = ClassCatalog.get(className)
		if info then
			CombatServerService:GiveWeapon(player, info.StarterWeapon)
		end
	end)
end

return Module
