--!strict

const WaveTuning = require("@game/ServerScriptService/Modules/Data/WaveTuning")

const WaveServerService = require("../SystemPackage/WaveServerService")

local Module = {}

function Module:Init()
	WaveServerService:SetTuning(WaveTuning)
end

return Module
