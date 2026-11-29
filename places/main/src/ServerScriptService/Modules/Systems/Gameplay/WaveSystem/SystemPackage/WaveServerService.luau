--!strict

const Players = game:GetService("Players")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const WaveNetwork = require("./WaveNetwork")
const WavePlanner = require("./WavePlanner")
const WaveSharedService = require("./WaveSharedService")
const WaveTypes = require("./WaveTypes")

const POLL_SECONDS = 0.5

type Phase = WaveTypes.Phase
type WavePlan = WaveTypes.WavePlan
type WaveTuning = WaveTypes.WaveTuning

export type EnemyHooks = {
	Spawn: (enemyId: string, healthMultiplier: number) -> (),
	GetCount: () -> number,
	ClearAll: () -> (),
}

local Module = setmetatable({}, WaveSharedService)

-- Fires with the wave number and its plan when the last enemy of a wave dies.
Module.WaveCleared = Signal.new() :: Signal.Signal<number, WavePlan>
-- Fires when a lost run is over, just before the next run starts at wave 1.
Module.RunReset = Signal.new() :: Signal.Signal<>

local tuning: WaveTuning? = nil
local hooks: EnemyHooks? = nil
local isCoreDestroyed = false
local random = Random.new()

local function setState(name: string, value: any)
	WaveNetwork.State:SetAttribute(name, value)
end

local function setPhase(phase: Phase, duration: number)
	setState("Phase", phase)
	setState("PhaseEndsAt", if duration > 0 then workspace:GetServerTimeNow() + duration else 0)
end

local function getTuning(): WaveTuning
	assert(tuning, "WaveServerService needs SetTuning before it starts")
	return tuning
end

local function getHooks(): EnemyHooks
	assert(hooks, "WaveServerService needs SetEnemyHooks before it starts")
	return hooks
end

function Module:SetTuning(waveTuning: WaveTuning)
	tuning = waveTuning
end

--[[
	Connects the waves to the enemies: how to spawn one, count the living,
	and remove them all.
]]
function Module:SetEnemyHooks(enemyHooks: EnemyHooks)
	hooks = enemyHooks
end

--[[
	Removes core health. Only enemies in a running wave can hurt the core.
]]
function Module:DamageCore(amount: number)
	if isCoreDestroyed or WaveSharedService:GetPhase() ~= "Wave" then
		return
	end

	local health = math.max(0, WaveSharedService:GetCoreHealth() - amount)
	setState("CoreHealth", health)
	if health == 0 then
		isCoreDestroyed = true
	end
end

-- Interleaves the groups so a wave mixes its enemy types, with bosses last.
local function buildSpawnQueue(plan: WavePlan): { string }
	local queue: { string } = {}
	local bosses: { string } = {}
	for index, group in plan.Spawns do
		local isBossGroup = plan.Boss ~= "None" and index == #plan.Spawns
		for _ = 1, group.Count do
			table.insert(if isBossGroup then bosses else queue, group.EnemyId)
		end
	end

	for index = #queue, 2, -1 do
		local swap = random:NextInteger(1, index)
		queue[index], queue[swap] = queue[swap], queue[index]
	end
	table.move(bosses, 1, #bosses, #queue + 1, queue)
	return queue
end

-- Runs one wave and returns whether the core survived it.
local function runWave(plan: WavePlan): boolean
	local enemyHooks = getHooks()
	local waveTuning = getTuning()
	setPhase("Wave", 0)
	setState("Boss", plan.Boss)

	local queue = buildSpawnQueue(plan)
	for index, enemyId in queue do
		if isCoreDestroyed then
			return false
		end
		-- Expected failures: an enemy id with no config, or a dropped-in model
		-- missing its Humanoid or root. Skipping one enemy beats stopping the game.
		local spawned, spawnError = pcall(function()
			enemyHooks.Spawn(enemyId, plan.HealthMultiplier)
		end)
		if not spawned then
			warn(`Couldn't spawn enemy "{enemyId}": {spawnError}`)
		end
		setState("EnemiesLeft", enemyHooks.GetCount() + #queue - index)
		task.wait(waveTuning.SpawnInterval)
	end

	while enemyHooks.GetCount() > 0 do
		if isCoreDestroyed then
			return false
		end
		setState("EnemiesLeft", enemyHooks.GetCount())
		task.wait(POLL_SECONDS)
	end

	setState("EnemiesLeft", 0)
	setState("Boss", "None")
	return not isCoreDestroyed
end

local function waitForPlayers()
	if #Players:GetPlayers() > 0 then
		return
	end
	setPhase("Waiting", 0)
	repeat
		task.wait(POLL_SECONDS)
	until #Players:GetPlayers() > 0
end

local function startRun()
	local waveTuning = getTuning()
	isCoreDestroyed = false
	setState("Wave", 1)
	setState("CoreMaxHealth", waveTuning.CoreMaxHealth)
	setState("CoreHealth", waveTuning.CoreMaxHealth)
	setState("EnemiesLeft", 0)
	setState("Boss", "None")
	setState("HasWon", false)
end

local function runForever()
	while true do
		startRun()
		local waveTuning = getTuning()
		local wave = 1

		while true do
			waitForPlayers()
			setState("Wave", wave)
			local prep = if wave == 1 then waveTuning.FirstPrepDuration else waveTuning.PrepDuration
			setPhase("Prep", prep)
			task.wait(prep)

			local plan = WavePlanner.plan(wave, #Players:GetPlayers(), waveTuning)
			if not runWave(plan) then
				break
			end

			if wave == waveTuning.FinalWave then
				setState("HasWon", true)
			end
			setPhase("Payout", waveTuning.PayoutDuration)
			Module.WaveCleared:Fire(wave, plan)
			task.wait(waveTuning.PayoutDuration)
			wave += 1
		end

		setPhase("GameOver", waveTuning.GameOverDuration)
		setState("Boss", "None")
		getHooks().ClearAll()
		task.wait(waveTuning.GameOverDuration)
		Module.RunReset:Fire()
	end
end

function Module:Start()
	task.spawn(runForever)
end

return Module
