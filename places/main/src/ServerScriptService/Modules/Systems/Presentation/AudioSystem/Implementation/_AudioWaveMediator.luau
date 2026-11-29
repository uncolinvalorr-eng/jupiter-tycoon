--!strict

const WaveSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveSharedService"
)

const AudioClientService = require("../SystemPackage/AudioClientService")

-- The music follows the run: Calm between waves, Combat during one, Boss
-- during a boss wave, and silence after the core falls. Each turn of the run
-- also plays a stinger sound.

local Module = {}

local lastPhase = ""
local lastBoss = "None"

local function moodFor(phase: string, boss: string): string?
	if phase == "Wave" then
		return if boss == "None" then "Combat" else "Boss"
	elseif phase == "GameOver" then
		return nil
	end
	return "Calm"
end

local function refresh()
	local phase = WaveSharedService:GetPhase()
	local boss = WaveSharedService:GetBoss()

	if phase ~= lastPhase then
		if phase == "Wave" then
			AudioClientService:PlaySound("WaveStart")
		elseif phase == "Payout" then
			AudioClientService:PlaySound("WaveCleared")
		elseif phase == "GameOver" then
			AudioClientService:PlaySound("GameOver")
		end
	end
	if boss ~= lastBoss and boss ~= "None" then
		AudioClientService:PlaySound("BossIncoming")
	end
	lastPhase = phase
	lastBoss = boss

	AudioClientService:SetMood(moodFor(phase, boss))
end

function Module:Start()
	-- The server sets Phase and Boss together; deferring sees both at once.
	local isQueued = false
	WaveSharedService.State.AttributeChanged:Connect(function()
		if isQueued then
			return
		end
		isQueued = true
		task.defer(function()
			isQueued = false
			refresh()
		end)
	end)

	lastPhase = WaveSharedService:GetPhase()
	lastBoss = WaveSharedService:GetBoss()
	AudioClientService:SetMood(moodFor(lastPhase, lastBoss))
end

return Module
