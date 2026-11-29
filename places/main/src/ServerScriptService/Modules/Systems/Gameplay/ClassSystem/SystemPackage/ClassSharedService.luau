--!strict

const Players = game:GetService("Players")

-- The server writes both attributes on each Player, so every client can read them.
const CLASS_ATTRIBUTE = "Class"
const DUTIES_ATTRIBUTE = "Duties"

local Module = {}
Module.__index = Module

Module.ClassAttribute = CLASS_ATTRIBUTE
Module.DutiesAttribute = DUTIES_ATTRIBUTE

local classOrder: { string } = {}

--[[
	Sets the game's classes, in menu order. A setup calls this on both realms.
]]
function Module:SetClasses(order: { string })
	classOrder = table.clone(order)
end

function Module:GetClasses(): { string }
	return classOrder
end

function Module:GetClass(player: Player): string?
	local value = player:GetAttribute(CLASS_ATTRIBUTE)
	if typeof(value) == "string" and value ~= "" then
		return value
	end
	return nil
end

--[[
	Returns the duties the player holds, in class order: their own class's,
	plus any dealt to them from classes nobody plays.
]]
function Module:GetDuties(player: Player): { string }
	local value = player:GetAttribute(DUTIES_ATTRIBUTE)
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	return string.split(value, ",")
end

function Module:HasDuty(player: Player, duty: string): boolean
	return table.find(self:GetDuties(player), duty) ~= nil
end

function Module:GetPlayerWithClass(className: string): Player?
	for _, player in Players:GetPlayers() do
		if self:GetClass(player) == className then
			return player
		end
	end
	return nil
end

return Module
