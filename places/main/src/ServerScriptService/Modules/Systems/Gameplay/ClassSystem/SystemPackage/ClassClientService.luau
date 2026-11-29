--!strict

const ClassNetwork = require("./ClassNetwork")
const ClassSharedService = require("./ClassSharedService")

local Module = setmetatable({}, ClassSharedService)

--[[
	Asks the server for a class. The server ignores the request when the
	class is taken or the player already has one.
]]
function Module:RequestClass(className: string)
	ClassNetwork.SelectClass:FireServer(className)
end

return Module
