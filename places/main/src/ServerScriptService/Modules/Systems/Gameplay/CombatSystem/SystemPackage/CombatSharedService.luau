--!strict

const CombatTypes = require("./CombatTypes")

type WeaponConfig = CombatTypes.WeaponConfig

-- Multipliers on a player's weapons: 1 changes nothing, 1.1 is 10% more.
export type Modifiers = {
	Damage: number,
	FireRate: number,
	ReloadSpeed: number,
	MagazineSize: number,
}

const NO_MODIFIERS: Modifiers = {
	Damage = 1,
	FireRate = 1,
	ReloadSpeed = 1,
	MagazineSize = 1,
}

local Module = {}
Module.__index = Module

-- Attributes the server keeps on each weapon Tool, so clients can read them.
Module.WeaponIdAttribute = "WeaponId"
Module.AmmoAttribute = "Ammo"
Module.ReloadingAttribute = "Reloading"

local weapons: { [string]: WeaponConfig } = {}
local getModifiers: (player: Player) -> Modifiers = function(_player)
	return NO_MODIFIERS
end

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
	Sets what scales a player's weapons: a function returning their
	multipliers. Both realms need the same answer, so the client's shots
	keep pace with what the server accepts.
]]
function Module:SetModifierProvider(provider: (player: Player) -> Modifiers)
	getModifiers = provider
end

--[[
	The weapon as this player fires it, with their modifiers applied, or nil
	for an unknown weapon.
]]
function Module:GetEffectiveWeapon(player: Player, weaponId: string): WeaponConfig?
	local base = weapons[weaponId]
	if not base then
		return nil
	end
	local modifiers = getModifiers(player)
	local effective = table.clone(base)
	effective.Damage = base.Damage * modifiers.Damage
	effective.FireRate = base.FireRate * modifiers.FireRate
	effective.ReloadTime = base.ReloadTime / modifiers.ReloadSpeed
	effective.MagazineSize = math.max(1, math.floor(base.MagazineSize * modifiers.MagazineSize))
	return effective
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
