--!strict

const WaveNetwork = require("./WaveNetwork")
const WaveTypes = require("./WaveTypes")

type BossKind = WaveTypes.BossKind
type Phase = WaveTypes.Phase

local Module = {}
Module.__index = Module

--[[
	The Configuration whose attributes hold the run's state: Phase, Wave,
	PhaseEndsAt (server time, 0 when the phase has no timer), CoreHealth,
	CoreMaxHealth, EnemiesLeft, Boss, and HasWon. Listen for changes with
	GetAttributeChangedSignal.
]]
Module.State = WaveNetwork.State

local function readNumber(name: string): number
	local value = WaveNetwork.State:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

function Module:GetPhase(): Phase
	local value = WaveNetwork.State:GetAttribute("Phase")
	if value == "Prep" or value == "Wave" or value == "Payout" or value == "GameOver" then
		return value
	end
	return "Waiting"
end

function Module:GetBoss(): BossKind
	local value = WaveNetwork.State:GetAttribute("Boss")
	if value == "MiniBoss" or value == "Boss" then
		return value
	end
	return "None"
end

function Module:GetWave(): number
	return readNumber("Wave")
end

function Module:GetPhaseEndsAt(): number
	return readNumber("PhaseEndsAt")
end

function Module:GetCoreHealth(): number
	return readNumber("CoreHealth")
end

function Module:GetCoreMaxHealth(): number
	return readNumber("CoreMaxHealth")
end

function Module:GetEnemiesLeft(): number
	return readNumber("EnemiesLeft")
end

function Module:HasWon(): boolean
	return WaveNetwork.State:GetAttribute("HasWon") == true
end

return Module
