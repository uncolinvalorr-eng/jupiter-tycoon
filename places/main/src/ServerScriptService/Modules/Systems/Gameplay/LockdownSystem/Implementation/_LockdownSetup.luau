--!strict

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)
const MapServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/MapSystem/SystemPackage/MapServerService"
)
const WaveSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveSharedService"
)

const LockdownServerService = require("../SystemPackage/LockdownServerService")

-- The tycoon building locks for every wave, so everyone has to defend, and
-- opens again once the wave ends.

local Module = {}

local function playAtDoors(effectId: string, doors: { BasePart })
	for _, door in doors do
		EffectsServerService:Play(effectId, door.CFrame)
	end
end

local function followPhase()
	if WaveSharedService:GetPhase() == "Wave" then
		LockdownServerService:Lock()
	else
		LockdownServerService:Unlock()
	end
end

function Module:Init()
	LockdownServerService.Locked:Connect(function(doors)
		playAtDoors("DoorsClose", doors)
	end)
	LockdownServerService.Unlocked:Connect(function(doors)
		playAtDoors("DoorsOpen", doors)
	end)
end

function Module:Start()
	local building = MapServerService:GetMap().Building
	if not building then
		return
	end
	LockdownServerService:SetBuilding(building)
	WaveSharedService.State:GetAttributeChangedSignal("Phase"):Connect(followPhase)
	followPhase()
end

return Module
