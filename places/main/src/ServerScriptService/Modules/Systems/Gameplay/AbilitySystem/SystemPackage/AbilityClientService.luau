--!strict

const ContextActionService = game:GetService("ContextActionService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const AbilityNetwork = require("./AbilityNetwork")
const AbilitySharedService = require("./AbilitySharedService")

const ACTION = "UseAbility"
const AIM_DISTANCE = 500
-- How often the touch button's countdown text updates.
const TITLE_REFRESH_SECONDS = 0.25

local Module = setmetatable({}, AbilitySharedService)

-- The point under the mouse, or under the last touch on a phone.
local function getAimPoint(): Vector3
	local camera = workspace.CurrentCamera
	local location = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(location.X, location.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = Players.LocalPlayer.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	local result = workspace:Raycast(ray.Origin, ray.Direction * AIM_DISTANCE, params)
	return if result then result.Position else ray.Origin + ray.Direction * AIM_DISTANCE
end

--[[
	Asks the server to use this player's ability, aimed where they're
	pointing. The server ignores it while the ability recharges.
]]
function Module:RequestActivate()
	local player = Players.LocalPlayer
	if not AbilitySharedService:GetAbility(player) then
		return
	end
	if workspace:GetServerTimeNow() < AbilitySharedService:GetReadyAt(player) then
		return
	end
	AbilityNetwork.Activate:FireServer(getAimPoint())
end

--[[
	Seconds until this player's ability is ready, or 0 when it is.
]]
function Module:GetSecondsLeft(): number
	return math.max(
		0,
		AbilitySharedService:GetReadyAt(Players.LocalPlayer) - workspace:GetServerTimeNow()
	)
end

local function onAction(
	_actionName: string,
	inputState: Enum.UserInputState
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		Module:RequestActivate()
	end
	return Enum.ContextActionResult.Pass
end

-- The touch button shows the ability's name, or its countdown while recharging.
local function refreshTitle()
	local ability = AbilitySharedService:GetAbility(Players.LocalPlayer)
	if not ability then
		ContextActionService:SetTitle(ACTION, "")
		return
	end
	local secondsLeft = Module:GetSecondsLeft()
	ContextActionService:SetTitle(
		ACTION,
		if secondsLeft > 0 then `{math.ceil(secondsLeft)}` else ability.DisplayName
	)
end

function Module:Init()
	ContextActionService:BindAction(ACTION, onAction, true, Enum.KeyCode.E, Enum.KeyCode.ButtonB)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed < TITLE_REFRESH_SECONDS then
			return
		end
		elapsed = 0
		refreshTitle()
	end)
end

return Module
