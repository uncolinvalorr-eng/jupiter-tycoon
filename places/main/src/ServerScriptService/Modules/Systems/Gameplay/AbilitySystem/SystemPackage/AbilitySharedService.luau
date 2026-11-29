--!strict

const AbilityTypes = require("./AbilityTypes")

type AbilityConfig = AbilityTypes.AbilityConfig

-- The server writes this on each Player: the server time the ability is ready again.
const READY_AT_ATTRIBUTE = "AbilityReadyAt"

local Module = {}
Module.__index = Module

Module.ReadyAtAttribute = READY_AT_ATTRIBUTE

local abilities: { [string]: AbilityConfig } = {}
local resolveKey: (player: Player) -> string? = function(_player)
	return nil
end

--[[
	Sets the abilities, keyed by what decides a player's ability (their class
	in this game). A setup calls this on both realms.
]]
function Module:SetAbilities(byKey: { [string]: AbilityConfig })
	abilities = byKey
end

--[[
	Sets how to find a player's ability key: a function returning it, or nil
	while the player has no ability.
]]
function Module:SetKeyResolver(resolver: (player: Player) -> string?)
	resolveKey = resolver
end

function Module:GetAbility(player: Player): AbilityConfig?
	local key = resolveKey(player)
	return if key then abilities[key] else nil
end

--[[
	The server time the player's ability is ready again; 0 when it has never
	been used.
]]
function Module:GetReadyAt(player: Player): number
	local value = player:GetAttribute(READY_AT_ATTRIBUTE)
	return if typeof(value) == "number" then value else 0
end

return Module
