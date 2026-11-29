--!strict

const AbilityCatalog = require("@game/ServerScriptService/Modules/Data/AbilityCatalog")

const ClassSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassSharedService"
)

const AbilitySharedService = require("../SystemPackage/AbilitySharedService")

-- Each class has one ability, keyed by class name.

local Module = {}

function Module:Init()
	AbilitySharedService:SetAbilities(AbilityCatalog.ByClass)
	AbilitySharedService:SetKeyResolver(function(player)
		return ClassSharedService:GetClass(player)
	end)
end

return Module
