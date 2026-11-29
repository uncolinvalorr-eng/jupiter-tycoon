--!strict

-- A grey-box map with every marker a real map needs, so the game runs before
-- one is built. Build your own with the same names (see places/main/maps/README.md).

const TycoonCatalog = require("@game/ServerScriptService/Modules/Data/TycoonCatalog")

const DECK_COLOR = Color3.fromRGB(214, 190, 160)
const LANE_COLOR = Color3.fromRGB(170, 140, 115)
const MARKER_COLOR = Color3.fromRGB(255, 255, 0)
const RIFT_COLOR = Color3.fromRGB(140, 60, 220)

const CORE_POSITION = Vector3.new(0, 6, -150)

-- The conveyor runs along X behind the core, carrying drops toward -X.
const CONVEYOR_Z = -185
const CONVEYOR_LENGTH = 150
const CONVEYOR_WIDTH = 4
-- Droppers alternate sides of the conveyor, from its far end toward the collector.
const DROPPER_START_X = 70
const DROPPER_SPACING = 12
const DROPPER_SIDE_OFFSET = 6
-- Upgraders sit on the conveyor past the last dropper, so every drop rides through them.
const UPGRADER_START_X = -30
const UPGRADER_SPACING = 15
-- Buttons stand this far out from what they buy, along the walkways.
const BUTTON_OFFSET = 8

local Module = {}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildRift(model: Model)
	-- The one wide lane enemies pour out of and cross to reach the base.
	local lane =
		makePart(model, "Lane", Vector3.new(150, 0.1, 340), CFrame.new(0, 0.05, 25), LANE_COLOR)
	lane.CanCollide = false

	local rift =
		makePart(model, "Rift", Vector3.new(150, 1, 24), CFrame.new(0, 0.5, 188), RIFT_COLOR)
	rift.Material = Enum.Material.Neon
	rift.Transparency = 0.4
	rift.CanCollide = false

	local glow =
		makePart(model, "RiftWall", Vector3.new(170, 40, 2), CFrame.new(0, 20, 205), RIFT_COLOR)
	glow.Material = Enum.Material.Neon
	glow.Transparency = 0.5
	glow.CanCollide = false
end

local function buildTycoon(model: Model)
	local tycoon = Instance.new("Folder")
	tycoon.Name = "Tycoon"
	tycoon.Parent = model

	local conveyor = makePart(
		tycoon,
		"Conveyor",
		Vector3.new(CONVEYOR_LENGTH, 1, CONVEYOR_WIDTH),
		CFrame.new(0, 0.5, CONVEYOR_Z),
		Color3.fromRGB(40, 40, 45)
	)
	conveyor.Material = Enum.Material.DiamondPlate

	makePart(
		tycoon,
		"Collector",
		Vector3.new(6, 4, 6),
		CFrame.new(-CONVEYOR_LENGTH / 2 - 4, 2, CONVEYOR_Z),
		Color3.fromRGB(60, 200, 90)
	)

	local items = Instance.new("Folder")
	items.Name = "Items"
	items.Parent = tycoon
	local buttons = Instance.new("Folder")
	buttons.Name = "Buttons"
	buttons.Parent = tycoon

	local dropperCount = 0
	local upgraderCount = 0
	for _, item in TycoonCatalog.Items do
		local itemCFrame: CFrame
		local buttonPosition: Vector3
		if item.Kind == "Dropper" then
			dropperCount += 1
			local side = if dropperCount % 2 == 1 then 1 else -1
			local slot = math.ceil(dropperCount / 2) - 1
			local x = DROPPER_START_X - slot * DROPPER_SPACING
			local z = CONVEYOR_Z + side * DROPPER_SIDE_OFFSET
			itemCFrame = CFrame.new(x, 0.5, z)
			buttonPosition = Vector3.new(x, 0.5, z + side * BUTTON_OFFSET)
		else
			upgraderCount += 1
			local x = UPGRADER_START_X - (upgraderCount - 1) * UPGRADER_SPACING
			-- Turned so the spot's X axis spans the conveyor, which an upgrader arches over.
			itemCFrame = CFrame.new(x, 1.5, CONVEYOR_Z) * CFrame.Angles(0, math.rad(90), 0)
			buttonPosition = Vector3.new(x, 0.5, CONVEYOR_Z + DROPPER_SIDE_OFFSET + BUTTON_OFFSET)
		end

		local spotSize = if item.Kind == "Dropper"
			then Vector3.new(4, 1, 4)
			else Vector3.new(CONVEYOR_WIDTH + 2, 1, 3)
		makePart(items, item.Id, spotSize, itemCFrame, MARKER_COLOR)
		makePart(buttons, item.Id, Vector3.new(4, 1, 4), CFrame.new(buttonPosition), MARKER_COLOR)
	end
end

function Module.build(): Model
	local model = Instance.new("Model")
	model.Name = "PlaceholderMap"

	local deck = makePart(model, "Deck", Vector3.new(260, 4, 440), CFrame.new(0, -2, 0), DECK_COLOR)
	deck.Material = Enum.Material.Sand

	buildRift(model)
	buildTycoon(model)

	local core = makePart(
		model,
		"Core",
		Vector3.new(12, 12, 12),
		CFrame.new(CORE_POSITION),
		Color3.fromRGB(255, 140, 40)
	)
	core.Material = Enum.Material.Neon

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(100, 0.5, -165)
	spawn.Parent = model

	model.WorldPivot = CFrame.identity
	return model
end

return Module
