--!strict

const WeaponCatalog = require("@game/ServerScriptService/Modules/Data/WeaponCatalog")

const CombatSharedService = require("../SystemPackage/CombatSharedService")

local Module = {}

function Module:Init()
	CombatSharedService:SetWeapons(WeaponCatalog.Weapons)
end

return Module
