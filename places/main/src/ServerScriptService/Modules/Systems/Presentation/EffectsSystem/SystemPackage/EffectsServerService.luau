--!strict

const EffectsNetwork = require("./EffectsNetwork")

local Module = {}

--[[
	Plays an effect for every player. Effects are cosmetic, so they travel
	unreliably and a dropped one is never resent.
]]
function Module:Play(effectId: string, cframe: CFrame)
	EffectsNetwork.Play:FireAllClients(effectId, cframe)
end

--[[
	Draws a bullet's path for every player, unreliably like other effects.
]]
function Module:PlayTracer(origin: Vector3, target: Vector3)
	EffectsNetwork.Tracer:FireAllClients(origin, target)
end

return Module
