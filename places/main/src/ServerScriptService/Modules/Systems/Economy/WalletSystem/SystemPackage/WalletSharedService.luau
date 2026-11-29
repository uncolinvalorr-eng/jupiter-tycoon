--!strict

-- The server mirrors each balance into this attribute on the Player.
const CASH_ATTRIBUTE = "Cash"

local Module = {}
Module.__index = Module

Module.CashAttribute = CASH_ATTRIBUTE

function Module:GetCash(player: Player): number
	local value = player:GetAttribute(CASH_ATTRIBUTE)
	return if typeof(value) == "number" then value else 0
end

return Module
