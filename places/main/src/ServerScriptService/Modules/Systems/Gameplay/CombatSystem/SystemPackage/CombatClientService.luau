--!strict

const ContextActionService = game:GetService("ContextActionService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const CombatNetwork = require("./CombatNetwork")
const CombatSharedService = require("./CombatSharedService")

const AIM_DISTANCE = 1000
const RELOAD_ACTION = "Reload"

export type Effects = {
	-- Once per shot, at the gun.
	Fired: (origin: Vector3) -> (),
	Tracer: (origin: Vector3, target: Vector3) -> (),
	Hit: (position: Vector3) -> (),
}

local Module = setmetatable({}, CombatSharedService)

local effects: Effects = {
	Fired = function(_origin) end,
	Tracer = function(_origin, _target) end,
	Hit = function(_position) end,
}
local equippedTool: Tool? = nil
local boundTools: { [Tool]: true? } = {}
local isTriggerHeld = false
local lastShotAt = 0
local random = Random.new()

--[[
	Sets how shots look on this client: a tracer from the gun to where each
	pellet ended, and an effect where a pellet hit something.
]]
function Module:SetEffects(newEffects: Effects)
	effects = newEffects
end

local function getExcluded(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = Players.LocalPlayer.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	return params
end

-- The point under the mouse, or under the last touch on a phone.
local function getAimTarget(): Vector3
	local camera = workspace.CurrentCamera
	local location = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(location.X, location.Y)
	local result = workspace:Raycast(ray.Origin, ray.Direction * AIM_DISTANCE, getExcluded())
	return if result then result.Position else ray.Origin + ray.Direction * AIM_DISTANCE
end

local function getMuzzle(character: Model?): Vector3?
	if not character then
		return nil
	end
	local tool = character:FindFirstChildOfClass("Tool")
	local muzzle = if tool then tool:FindFirstChild("Muzzle", true) else nil
	if muzzle and muzzle:IsA("Attachment") then
		return muzzle.WorldPosition
	end
	local handle = if tool then tool:FindFirstChild("Handle") else nil
	if handle and handle:IsA("BasePart") then
		return handle.Position
	end
	local head = character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.Position else nil
end

local function drawShot(origin: Vector3, endPoints: { Vector3 }, hitPoints: { Vector3 })
	effects.Fired(origin)
	for _, endPoint in endPoints do
		effects.Tracer(origin, endPoint)
	end
	for _, hitPoint in hitPoints do
		effects.Hit(hitPoint)
	end
end

-- Draws this player's own shot right away instead of waiting for the server's.
local function predictShot(spread: number, pellets: number, range: number, aimTarget: Vector3)
	local character = Players.LocalPlayer.Character
	local head = if character then character:FindFirstChild("Head") else nil
	local muzzle = getMuzzle(character)
	if not head or not head:IsA("BasePart") or not muzzle then
		return
	end

	local params = getExcluded()
	local endPoints: { Vector3 } = {}
	local hitPoints: { Vector3 } = {}
	local aim = CFrame.lookAt(head.Position, aimTarget)
	for _ = 1, pellets do
		local angle = math.rad(spread) * math.sqrt(random:NextNumber())
		local roll = random:NextNumber() * 2 * math.pi
		local direction = (aim * CFrame.Angles(0, 0, roll) * CFrame.Angles(angle, 0, 0)).LookVector
			* range
		local result = workspace:Raycast(head.Position, direction, params)
		if result then
			table.insert(endPoints, result.Position)
			table.insert(hitPoints, result.Position)
		else
			table.insert(endPoints, head.Position + direction)
		end
	end
	drawShot(muzzle, endPoints, hitPoints)
end

local function tryFire()
	local tool = equippedTool
	local weaponId = if tool then CombatSharedService:GetWeaponId(tool) else nil
	local config = if weaponId
		then CombatSharedService:GetEffectiveWeapon(Players.LocalPlayer, weaponId)
		else nil
	if not tool or not config then
		return
	end

	local ammo = tool:GetAttribute(CombatSharedService.AmmoAttribute)
	if tool:GetAttribute(CombatSharedService.ReloadingAttribute) == true then
		return
	end
	if typeof(ammo) ~= "number" or ammo <= 0 then
		CombatNetwork.Reload:FireServer()
		return
	end

	local now = os.clock()
	if now - lastShotAt < 1 / config.FireRate then
		return
	end
	lastShotAt = now

	local aimTarget = getAimTarget()
	CombatNetwork.Fire:FireServer(aimTarget)
	predictShot(config.Spread, config.Pellets, config.Range, aimTarget)
end

local function onToolAdded(tool: Tool)
	if not CombatSharedService:GetWeaponId(tool) then
		return
	end
	equippedTool = tool

	-- An unequipped Tool goes back to the Backpack and returns here when equipped again.
	if boundTools[tool] then
		return
	end
	boundTools[tool] = true
	tool.Destroying:Once(function()
		boundTools[tool] = nil
	end)

	tool.Activated:Connect(function()
		isTriggerHeld = true
		tryFire()
	end)
	tool.Deactivated:Connect(function()
		isTriggerHeld = false
	end)
end

local function onCharacterAdded(character: Model)
	equippedTool = nil
	isTriggerHeld = false
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			onToolAdded(child)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child == equippedTool then
			equippedTool = nil
			isTriggerHeld = false
		end
	end)
end

local function onHeartbeat()
	local tool = equippedTool
	if not isTriggerHeld or not tool then
		return
	end
	local weaponId = CombatSharedService:GetWeaponId(tool)
	local config = if weaponId then CombatSharedService:GetWeapon(weaponId) else nil
	if config and config.IsAutomatic then
		tryFire()
	end
end

local function onShot(shooter: Player, endPoints: { Vector3 }, hitPoints: { Vector3 })
	if shooter == Players.LocalPlayer then
		return
	end
	local muzzle = getMuzzle(shooter.Character)
	if muzzle then
		drawShot(muzzle, endPoints, hitPoints)
	end
end

local function onReloadAction(
	_actionName: string,
	inputState: Enum.UserInputState
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin and equippedTool then
		CombatNetwork.Reload:FireServer()
	end
	return Enum.ContextActionResult.Pass
end

function Module:Init()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end

	RunService.Heartbeat:Connect(onHeartbeat)
	CombatNetwork.Shot.OnClientEvent:Connect(onShot)
	ContextActionService:BindAction(
		RELOAD_ACTION,
		onReloadAction,
		true,
		Enum.KeyCode.R,
		Enum.KeyCode.ButtonX
	)
	ContextActionService:SetTitle(RELOAD_ACTION, "Reload")
end

return Module
