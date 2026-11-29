--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const mount = Vide.mount

local Module = {}

--[[
	Mounts a component that returns a ScreenGui into this player's PlayerGui.
	Waits for the PlayerGui on its own thread, so it can be called from Start.
]]
function Module:Mount(component: () -> ScreenGui)
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		mount(component, playerGui)
	end)
end

function Module:Init()
	Vide.strict = RunService:IsStudio()
end

return Module
