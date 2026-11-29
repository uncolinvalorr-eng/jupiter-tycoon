--!strict

const CombatTypes = require("./CombatTypes")

type WeaponConfig = CombatTypes.WeaponConfig

local Module = {}
Module.__index = Module

-- Attributes the server keeps on each weapon Tool, so clients can read them.
Module.WeaponIdAttribute = "WeaponId"
Module.AmmoAttribute = "Ammo"
Module.ReloadingAttribute = "Reloading"

local weapons: { [string]: WeaponConfig } = {}

--[[
	Sets the game's weapons, keyed by weapon id. A setup calls this on both
	realms.
]]
function Module:SetWeapons(weaponConfigs: { [string]: WeaponConfig })
	weapons = weaponConfigs
end

function Module:GetWeapon(weaponId: string): WeaponConfig?
	return weapons[weaponId]
end

--[[
	Returns the weapon id of a Tool this system made, or nil for any other
	Tool.
]]
function Module:GetWeaponId(tool: Tool): string?
	local value = tool:GetAttribute(Module.WeaponIdAttribute)
	return if typeof(value) == "string" then value else nil
end

return Module
