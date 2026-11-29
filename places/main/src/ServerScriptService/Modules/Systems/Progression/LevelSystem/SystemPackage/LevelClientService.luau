--!strict

const LevelNetwork = require("./LevelNetwork")
const LevelSharedService = require("./LevelSharedService")

local Module = setmetatable({}, LevelSharedService)

--[[
	Asks the server to put a point into a skill. The server ignores the
	request when the skill can't take one.
]]
function Module:RequestSpend(skillId: string)
	LevelNetwork.SpendPoint:FireServer(skillId)
end

return Module
