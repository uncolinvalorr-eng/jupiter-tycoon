--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

-- While locked, how often the building is checked for anyone who got inside.
const SWEEP_SECONDS = 0.5
-- Ejected players land spread around the exit, so they don't stack up.
const EXIT_SCATTER = 8

export type Building = {
	-- A box covering the inside of the building.
	Interior: BasePart,
	-- Where players inside are moved when the building locks.
	Exit: BasePart,
	-- Parts that block the doorways while locked, authored in their closed state.
	Doors: { BasePart },
}

local Module = {}

-- Fires when the doors close, with each door part.
Module.Locked = Signal.new() :: Signal.Signal<{ BasePart }>
-- Fires when the doors open, with each door part.
Module.Unlocked = Signal.new() :: Signal.Signal<{ BasePart }>

local building: Building? = nil
local closedTransparency: { [BasePart]: number } = {}
local isLocked = false
local random = Random.new()

local function setDoorsClosed(isClosed: boolean)
	local current = building
	if not current then
		return
	end
	for _, door in current.Doors do
		door.Transparency = if isClosed then closedTransparency[door] else 1
		door.CanCollide = isClosed
		door.CanQuery = isClosed
		door.CanTouch = isClosed
	end
end

local function isInside(interior: BasePart, position: Vector3): boolean
	local localPoint = interior.CFrame:PointToObjectSpace(position)
	local half = interior.Size / 2
	return math.abs(localPoint.X) <= half.X
		and math.abs(localPoint.Y) <= half.Y
		and math.abs(localPoint.Z) <= half.Z
end

-- Moves every living player inside the building out to its exit.
local function sweep()
	local current = building
	if not current then
		return
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if humanoid then humanoid.RootPart else nil
		if not character or not humanoid or not root or humanoid.Health <= 0 then
			continue
		end
		if isInside(current.Interior, root.Position) then
			local scatter = Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1))
				* EXIT_SCATTER
			character:PivotTo(CFrame.new(current.Exit.Position + scatter + Vector3.new(0, 4, 0)))
		end
	end
end

--[[
	Sets the building to lock. Its doors open right away, unless the
	building is already locked.
]]
function Module:SetBuilding(newBuilding: Building)
	building = newBuilding
	table.clear(closedTransparency)
	for _, door in newBuilding.Doors do
		closedTransparency[door] = door.Transparency
	end
	setDoorsClosed(isLocked)
end

function Module:IsLocked(): boolean
	return isLocked
end

--[[
	Closes the doors and moves everyone inside out to the exit. Anyone who
	gets in while it stays locked, such as by respawning, is moved out too.
]]
function Module:Lock()
	if isLocked then
		return
	end
	isLocked = true
	setDoorsClosed(true)
	sweep()
	if building then
		Module.Locked:Fire(building.Doors)
	end
end

function Module:Unlock()
	if not isLocked then
		return
	end
	isLocked = false
	setDoorsClosed(false)
	if building then
		Module.Unlocked:Fire(building.Doors)
	end
end

function Module:Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		if not isLocked then
			return
		end
		elapsed += deltaTime
		if elapsed < SWEEP_SECONDS then
			return
		end
		elapsed = 0
		sweep()
	end)
end

return Module
