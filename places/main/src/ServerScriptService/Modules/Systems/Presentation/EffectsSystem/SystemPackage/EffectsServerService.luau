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

return Module
