--!strict

const RunService = game:GetService("RunService")

const TycoonNetwork = require("./TycoonNetwork")
const TycoonTypes = require("./TycoonTypes")

type DropEvent = TycoonTypes.DropEvent

type ActiveDrop = {
	Duty: string,
	Visual: PVInstance,
	Points: { Vector3 },
	SegmentLengths: { number },
	TotalLength: number,
	StartedAt: number,
	Duration: number,
}

local Module = {}

local buildDrop: (duty: string) -> PVInstance = function(_duty)
	error("TycoonClientService needs SetDropBuilder before drops arrive")
end
local onArrived: (duty: string, position: Vector3) -> () = function(_duty, _position) end
local activeDrops: { ActiveDrop } = {}
local container: Folder? = nil

local function getContainer(): Folder
	if container and container.Parent then
		return container
	end
	local folder = Instance.new("Folder")
	folder.Name = "Drops"
	folder.Parent = workspace
	container = folder
	return folder
end

--[[
	Sets how a drop looks: a function returning a new Part or Model for the
	duty whose dropper made it. This service moves and destroys it.
]]
function Module:SetDropBuilder(builder: (duty: string) -> PVInstance)
	buildDrop = builder
end

--[[
	Sets what happens on this client when a drop reaches its collector.
]]
function Module:SetArrivalHandler(handler: (duty: string, position: Vector3) -> ())
	onArrived = handler
end

local function pointAlong(drop: ActiveDrop, distance: number): Vector3
	local remaining = distance
	for index, length in drop.SegmentLengths do
		if remaining <= length or index == #drop.SegmentLengths then
			local alpha = if length > 0 then math.clamp(remaining / length, 0, 1) else 1
			return drop.Points[index]:Lerp(drop.Points[index + 1], alpha)
		end
		remaining -= length
	end
	return drop.Points[#drop.Points]
end

local function onDropsSpawned(events: { DropEvent })
	local now = os.clock()
	for _, event in events do
		local lengths = {}
		local total = 0
		for index = 1, #event.Points - 1 do
			local length = (event.Points[index + 1] - event.Points[index]).Magnitude
			table.insert(lengths, length)
			total += length
		end
		if total <= 0 then
			continue
		end

		local visual = buildDrop(event.Duty)
		visual:PivotTo(CFrame.new(event.Points[1]))
		visual.Parent = getContainer()
		table.insert(activeDrops, {
			Duty = event.Duty,
			Visual = visual,
			Points = event.Points,
			SegmentLengths = lengths,
			TotalLength = total,
			StartedAt = now,
			Duration = event.Duration,
		})
	end
end

local function updateDrops()
	local now = os.clock()
	for index = #activeDrops, 1, -1 do
		local drop = activeDrops[index]
		local progress = (now - drop.StartedAt) / drop.Duration
		if progress >= 1 then
			drop.Visual:Destroy()
			onArrived(drop.Duty, drop.Points[#drop.Points])
			activeDrops[index] = activeDrops[#activeDrops]
			activeDrops[#activeDrops] = nil
		else
			drop.Visual:PivotTo(CFrame.new(pointAlong(drop, progress * drop.TotalLength)))
		end
	end
end

function Module:Init()
	TycoonNetwork.DropsSpawned.OnClientEvent:Connect(onDropsSpawned)
	RunService.Heartbeat:Connect(updateDrops)
end

return Module
