--!strict

-- A grey-box Jupiter station with every marker a real map needs, so the game
-- runs before one is built. Build your own with the same names (see
-- places/main/maps/README.md). Nothing here but the markers is read by code.

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const TycoonCatalog = require("@game/ServerScriptService/Modules/Data/TycoonCatalog")

-- The deck: a floating metal platform in a valley of hills. +Z is the Rift
-- end, -Z the base.
const DECK_HALF_WIDTH = 170
const DECK_FRONT_Z = 230
const DECK_BACK_Z = -420
const DECK_COLOR = Color3.fromRGB(105, 92, 84)
const LANE_COLOR = Color3.fromRGB(132, 112, 96)
const BASE_COLOR = Color3.fromRGB(78, 72, 74)
const HAZARD_COLOR = Color3.fromRGB(255, 140, 40)
const METAL_COLOR = Color3.fromRGB(58, 56, 62)
const WALL_COLOR = Color3.fromRGB(150, 142, 136)
const MARKER_COLOR = Color3.fromRGB(255, 255, 0)

const CORE_POSITION = Vector3.new(0, 8, -80)
const RIFT_Z = 210
const RIFT_COLOR = Color3.fromRGB(150, 60, 210)

-- An invisible wall at the deck's edge keeps everyone off the hills.
const BARRIER_HEIGHT = 150

-- The tycoon building: a hangar with three doorways facing the core.
const BUILDING_HALF_WIDTH = 160
const BUILDING_FRONT_Z = -150
const BUILDING_BACK_Z = -405
const BUILDING_HEIGHT = 30
const WALL_THICKNESS = 3
const DOORWAY_XS = { -100, 0, 100 }
const DOORWAY_WIDTH = 24
const DOORWAY_HEIGHT = 18
-- Side walls: solid below and above a band of windows.
const WINDOW_BOTTOM = 12
const WINDOW_HEIGHT = 6

-- The tycoon: one conveyor running along X inside the building, carrying drops toward -X.
const CONVEYOR_Z = -230
const CONVEYOR_LENGTH = 280
const CONVEYOR_WIDTH = 4
-- Droppers alternate sides of the conveyor, from its far end toward the collector.
const DROPPER_START_X = 125
const DROPPER_SPACING = 16
const DROPPER_SIDE_OFFSET = 8
-- Upgraders sit on the conveyor past the last dropper, so every drop rides through them.
const UPGRADER_START_X = -25
const UPGRADER_SPACING = 30
-- Buttons stand this far out from what they buy, along the walkways.
const BUTTON_OFFSET = 11

-- Plots kept free at the back of the building for areas each duty will unlock later.
const AREA_Z = -360
const AREA_SIZE = Vector3.new(68, 0.6, 60)
const AREAS = {
	{ Name = "GunShop", Title = "GUN SHOP", Duty = "Vanguard", X = -112 },
	{ Name = "MedBay", Title = "MED BAY", Duty = "Medic", X = -37 },
	{ Name = "Refinery", Title = "REFINERY", Duty = "Miner", X = 37 },
	{ Name = "Workshop", Title = "WORKSHOP", Duty = "Engineer", X = 112 },
}

-- Jupiter's cloud bands, seen far off beyond the hills.
const CLOUD_Y = -90
const CLOUD_BAND_WIDTH = 320
const CLOUD_COLORS = {
	Color3.fromRGB(236, 206, 165),
	Color3.fromRGB(201, 128, 78),
	Color3.fromRGB(242, 226, 200),
	Color3.fromRGB(176, 98, 62),
	Color3.fromRGB(224, 170, 118),
}

-- Rings of hills around the deck, from the valley floor outward.
const HILL_RINGS = {
	{ Offset = 45, Y = -15, MinRadius = 30, MaxRadius = 48, Material = Enum.Material.Sandstone },
	{ Offset = 95, Y = 5, MinRadius = 40, MaxRadius = 65, Material = Enum.Material.Rock },
	{ Offset = 150, Y = 0, MinRadius = 45, MaxRadius = 72, Material = Enum.Material.Basalt },
}
const HILL_SPACING = 22
-- Height the hills rise or fall by, following smooth noise so ridges roll.
const HILL_ROLL = 25

local Module = {}

type PartOptions = {
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	options: PartOptions?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = if options and options.Material
		then options.Material
		else Enum.Material.SmoothPlastic
	part.Shape = if options and options.Shape then options.Shape else Enum.PartType.Block
	part.Transparency = if options and options.Transparency then options.Transparency else 0
	if options and options.CanCollide == false then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Scenery only: never collides, never blocks shots, casts no shadow.
local function makeScenery(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	options: PartOptions?
): Part
	local merged: PartOptions = {
		Material = if options then options.Material else nil,
		Shape = if options then options.Shape else nil,
		Transparency = if options then options.Transparency else nil,
		CanCollide = false,
	}
	local part = makePart(parent, name, size, cframe, color, merged)
	part.CastShadow = false
	return part
end

local function folder(parent: Instance, name: string): Folder
	local newFolder = Instance.new("Folder")
	newFolder.Name = name
	newFolder.Parent = parent
	return newFolder
end

local function dutyColor(duty: string): Color3
	local info = ClassCatalog.get(duty)
	return if info then info.Color else METAL_COLOR
end

local function addSurfaceText(part: BasePart, face: Enum.NormalId, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
end

local function buildDeck(model: Model)
	local length = DECK_FRONT_Z - DECK_BACK_Z
	local centerZ = (DECK_FRONT_Z + DECK_BACK_Z) / 2
	makePart(
		model,
		"Deck",
		Vector3.new(DECK_HALF_WIDTH * 2 + 10, 4, length + 10),
		CFrame.new(0, -2, centerZ),
		DECK_COLOR,
		{ Material = Enum.Material.DiamondPlate }
	)

	-- The lane: one wide road from the Rift to the core.
	local laneStart = RIFT_Z + 12
	local laneEnd = CORE_POSITION.Z + 20
	local laneLength = laneStart - laneEnd
	local laneZ = (laneStart + laneEnd) / 2
	makeScenery(
		model,
		"Lane",
		Vector3.new(200, 0.1, laneLength),
		CFrame.new(0, 0.05, laneZ),
		LANE_COLOR,
		{
			Material = Enum.Material.Metal,
		}
	)
	for _, side in { -1, 1 } do
		makeScenery(
			model,
			"LaneStripe",
			Vector3.new(1.5, 0.15, laneLength),
			CFrame.new(side * 100, 0.08, laneZ),
			HAZARD_COLOR,
			{ Material = Enum.Material.Neon }
		)
	end

	-- The base: a darker plate under the core and the building.
	local baseFront = CORE_POSITION.Z + 20
	local baseLength = baseFront - DECK_BACK_Z
	makeScenery(
		model,
		"BaseFloor",
		Vector3.new(DECK_HALF_WIDTH * 2, 0.1, baseLength),
		CFrame.new(0, 0.05, (baseFront + DECK_BACK_Z) / 2),
		BASE_COLOR,
		{ Material = Enum.Material.DiamondPlate }
	)
end

local function buildBarrier(model: Model)
	local barrier = folder(model, "Barrier")
	local length = DECK_FRONT_Z - DECK_BACK_Z
	local centerZ = (DECK_FRONT_Z + DECK_BACK_Z) / 2
	local walls = {
		{
			Size = Vector3.new(2, BARRIER_HEIGHT, length),
			Position = Vector3.new(-DECK_HALF_WIDTH - 1, 0, centerZ),
		},
		{
			Size = Vector3.new(2, BARRIER_HEIGHT, length),
			Position = Vector3.new(DECK_HALF_WIDTH + 1, 0, centerZ),
		},
		{
			Size = Vector3.new(DECK_HALF_WIDTH * 2, BARRIER_HEIGHT, 2),
			Position = Vector3.new(0, 0, DECK_FRONT_Z + 1),
		},
		{
			Size = Vector3.new(DECK_HALF_WIDTH * 2, BARRIER_HEIGHT, 2),
			Position = Vector3.new(0, 0, DECK_BACK_Z - 1),
		},
	}
	for _, wall in walls do
		local part = makePart(
			barrier,
			"Barrier",
			wall.Size,
			CFrame.new(wall.Position + Vector3.new(0, BARRIER_HEIGHT / 2, 0)),
			METAL_COLOR,
			{ Transparency = 1 }
		)
		-- Shots pass over it, so a tracer never stops on thin air.
		part.CanQuery = false
		part.CastShadow = false
	end
end

local function buildRift(model: Model)
	makePart(model, "Rift", Vector3.new(180, 1, 24), CFrame.new(0, 0.5, RIFT_Z), RIFT_COLOR, {
		Material = Enum.Material.Neon,
		Transparency = 0.45,
		CanCollide = false,
	})
	makeScenery(
		model,
		"RiftStorm",
		Vector3.new(200, 70, 4),
		CFrame.new(0, 35, DECK_FRONT_Z - 6),
		RIFT_COLOR,
		{ Material = Enum.Material.Neon, Transparency = 0.55 }
	)
end

local function buildCore(model: Model)
	makeScenery(
		model,
		"CorePad",
		Vector3.new(1, 44, 44),
		CFrame.new(CORE_POSITION.X, 0.5, CORE_POSITION.Z) * CFrame.Angles(0, 0, math.rad(90)),
		METAL_COLOR,
		{ Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder }
	)
	makePart(
		model,
		"Core",
		Vector3.new(14, 14, 14),
		CFrame.new(CORE_POSITION),
		Color3.fromRGB(255, 140, 40),
		{
			Material = Enum.Material.Neon,
		}
	)
	for _, corner in
		{
			Vector3.new(1, 0, 1),
			Vector3.new(-1, 0, 1),
			Vector3.new(1, 0, -1),
			Vector3.new(-1, 0, -1),
		}
	do
		makeScenery(
			model,
			"CorePylon",
			Vector3.new(3, 18, 3),
			CFrame.new(CORE_POSITION.X + corner.X * 16, 9, CORE_POSITION.Z + corner.Z * 16),
			HAZARD_COLOR,
			{ Material = Enum.Material.Neon }
		)
	end
end

-- A wall run along X between two X values, at a given Z.
local function wallAlongX(
	parent: Instance,
	fromX: number,
	toX: number,
	z: number,
	bottom: number,
	height: number
)
	local width = toX - fromX
	if width <= 0 then
		return
	end
	makePart(
		parent,
		"Wall",
		Vector3.new(width, height, WALL_THICKNESS),
		CFrame.new((fromX + toX) / 2, bottom + height / 2, z),
		WALL_COLOR,
		{ Material = Enum.Material.Concrete }
	)
end

local function buildBuilding(model: Model)
	local building = folder(model, "Building")
	local shell = folder(building, "Shell")
	local length = BUILDING_FRONT_Z - BUILDING_BACK_Z
	local centerZ = (BUILDING_FRONT_Z + BUILDING_BACK_Z) / 2
	local left = -BUILDING_HALF_WIDTH
	local right = BUILDING_HALF_WIDTH

	-- Front wall, broken by the doorways, with a lintel over each.
	local segmentStart = left
	for _, doorX in DOORWAY_XS do
		wallAlongX(
			shell,
			segmentStart,
			doorX - DOORWAY_WIDTH / 2,
			BUILDING_FRONT_Z,
			0,
			BUILDING_HEIGHT
		)
		wallAlongX(
			shell,
			doorX - DOORWAY_WIDTH / 2,
			doorX + DOORWAY_WIDTH / 2,
			BUILDING_FRONT_Z,
			DOORWAY_HEIGHT,
			BUILDING_HEIGHT - DOORWAY_HEIGHT
		)
		segmentStart = doorX + DOORWAY_WIDTH / 2
	end
	wallAlongX(shell, segmentStart, right, BUILDING_FRONT_Z, 0, BUILDING_HEIGHT)

	-- Back wall.
	wallAlongX(shell, left, right, BUILDING_BACK_Z, 0, BUILDING_HEIGHT)

	-- Side walls with a band of windows.
	for _, x in { left, right } do
		local upperHeight = BUILDING_HEIGHT - WINDOW_BOTTOM - WINDOW_HEIGHT
		makePart(
			shell,
			"Wall",
			Vector3.new(WALL_THICKNESS, WINDOW_BOTTOM, length),
			CFrame.new(x, WINDOW_BOTTOM / 2, centerZ),
			WALL_COLOR,
			{ Material = Enum.Material.Concrete }
		)
		makePart(
			shell,
			"Window",
			Vector3.new(WALL_THICKNESS * 0.5, WINDOW_HEIGHT, length),
			CFrame.new(x, WINDOW_BOTTOM + WINDOW_HEIGHT / 2, centerZ),
			Color3.fromRGB(255, 190, 130),
			{ Material = Enum.Material.Glass, Transparency = 0.5 }
		)
		makePart(
			shell,
			"Wall",
			Vector3.new(WALL_THICKNESS, upperHeight, length),
			CFrame.new(x, BUILDING_HEIGHT - upperHeight / 2, centerZ),
			WALL_COLOR,
			{ Material = Enum.Material.Concrete }
		)
	end

	-- Roof, with a glowing trim along the front.
	makePart(
		shell,
		"Roof",
		Vector3.new(BUILDING_HALF_WIDTH * 2 + 8, 2, length + 8),
		CFrame.new(0, BUILDING_HEIGHT + 1, centerZ),
		METAL_COLOR,
		{ Material = Enum.Material.CorrodedMetal }
	)
	makeScenery(
		shell,
		"RoofTrim",
		Vector3.new(BUILDING_HALF_WIDTH * 2 + 8, 0.6, 0.6),
		CFrame.new(0, BUILDING_HEIGHT + 0.2, BUILDING_FRONT_Z + 4.2),
		HAZARD_COLOR,
		{ Material = Enum.Material.Neon }
	)
	local sign = makePart(
		shell,
		"Sign",
		Vector3.new(60, 8, 1),
		CFrame.new(0, DOORWAY_HEIGHT + 6, BUILDING_FRONT_Z + WALL_THICKNESS / 2 + 0.5),
		METAL_COLOR,
		{ Material = Enum.Material.Metal }
	)
	addSurfaceText(sign, Enum.NormalId.Back, "JUPITER STATION")

	-- Ceiling lights, since the roof blocks the sun.
	for _, x in { -100, 0, 100 } do
		for _, z in { -190, -270, -350 } do
			local panel = makeScenery(
				shell,
				"CeilingLight",
				Vector3.new(16, 0.4, 4),
				CFrame.new(x, BUILDING_HEIGHT - 0.3, z),
				Color3.fromRGB(255, 236, 210),
				{ Material = Enum.Material.Neon }
			)
			local light = Instance.new("PointLight")
			light.Range = 60
			light.Brightness = 1.2
			light.Color = Color3.fromRGB(255, 232, 205)
			light.Parent = panel
		end
	end

	-- Markers the lockdown reads.
	makePart(
		building,
		"Interior",
		Vector3.new(
			BUILDING_HALF_WIDTH * 2 - WALL_THICKNESS,
			BUILDING_HEIGHT,
			length - WALL_THICKNESS
		),
		CFrame.new(0, BUILDING_HEIGHT / 2, centerZ),
		MARKER_COLOR
	)
	makePart(
		building,
		"Exit",
		Vector3.new(30, 1, 6),
		CFrame.new(0, 0.5, BUILDING_FRONT_Z + 16),
		MARKER_COLOR
	)
	local doors = folder(building, "Doors")
	for _, doorX in DOORWAY_XS do
		makePart(
			doors,
			"BlastDoor",
			Vector3.new(DOORWAY_WIDTH, DOORWAY_HEIGHT, 2),
			CFrame.new(doorX, DOORWAY_HEIGHT / 2, BUILDING_FRONT_Z),
			HAZARD_COLOR,
			{ Material = Enum.Material.DiamondPlate }
		)
	end
end

local function buildTycoon(model: Model)
	local tycoon = folder(model, "Tycoon")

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
		Vector3.new(8, 5, 8),
		CFrame.new(-CONVEYOR_LENGTH / 2 - 6, 2.5, CONVEYOR_Z),
		Color3.fromRGB(60, 200, 90)
	)

	local items = folder(tycoon, "Items")
	local buttons = folder(tycoon, "Buttons")

	local dropperCount = 0
	local upgraderCount = 0
	for _, item in TycoonCatalog.Items do
		local itemCFrame: CFrame
		local spotSize: Vector3
		local buttonPosition: Vector3
		if item.Kind == "Dropper" then
			dropperCount += 1
			local side = if dropperCount % 2 == 1 then 1 else -1
			local slot = math.ceil(dropperCount / 2) - 1
			local x = DROPPER_START_X - slot * DROPPER_SPACING
			local z = CONVEYOR_Z + side * DROPPER_SIDE_OFFSET
			itemCFrame = CFrame.new(x, 0.5, z)
			spotSize = Vector3.new(4, 1, 4)
			buttonPosition = Vector3.new(x, 0.5, z + side * BUTTON_OFFSET)
		else
			upgraderCount += 1
			local x = UPGRADER_START_X - (upgraderCount - 1) * UPGRADER_SPACING
			-- Turned so the spot's X axis spans the conveyor, which an upgrader arches over.
			itemCFrame = CFrame.new(x, 1.5, CONVEYOR_Z) * CFrame.Angles(0, math.rad(90), 0)
			spotSize = Vector3.new(CONVEYOR_WIDTH + 2, 1, 3)
			buttonPosition = Vector3.new(x, 0.5, CONVEYOR_Z + DROPPER_SIDE_OFFSET + BUTTON_OFFSET)
		end

		makePart(items, item.Id, spotSize, itemCFrame, MARKER_COLOR)
		makePart(buttons, item.Id, Vector3.new(4, 1, 4), CFrame.new(buttonPosition), MARKER_COLOR)
	end
end

local function buildAreas(model: Model)
	local areas = folder(model, "Areas")
	for _, area in AREAS do
		local plot = folder(areas, area.Name)
		local color = dutyColor(area.Duty):Lerp(BASE_COLOR, 0.6)
		makePart(plot, "Floor", AREA_SIZE, CFrame.new(area.X, AREA_SIZE.Y / 2, AREA_Z), color, {
			Material = Enum.Material.Metal,
		})
		local sign = makePart(
			plot,
			"Sign",
			Vector3.new(26, 9, 1),
			CFrame.new(area.X, 5, AREA_Z + AREA_SIZE.Z / 2 + 1),
			METAL_COLOR,
			{ Material = Enum.Material.Metal }
		)
		-- The back face points toward the conveyor, where players walk up from.
		addSurfaceText(sign, Enum.NormalId.Back, `{area.Title}\nCOMING SOON`)
	end
end

local function buildSky(model: Model)
	local scenery = folder(model, "Scenery")

	-- Parts top out at 2048 studs a side, so each band is three tiles long.
	local bandCount = 17
	for index = 1, bandCount do
		local z = (index - (bandCount + 1) / 2) * CLOUD_BAND_WIDTH
		local color = CLOUD_COLORS[(index - 1) % #CLOUD_COLORS + 1]
		for _, x in { -2048, 0, 2048 } do
			makeScenery(
				scenery,
				"CloudBand",
				Vector3.new(2048, 4, CLOUD_BAND_WIDTH),
				CFrame.new(x, CLOUD_Y, z),
				color
			)
		end
	end

	-- Moons hanging in the sky.
	makeScenery(
		scenery,
		"Io",
		Vector3.new(300, 300, 300),
		CFrame.new(-1800, 700, -3000),
		Color3.fromRGB(232, 202, 92),
		{
			Shape = Enum.PartType.Ball,
		}
	)
	makeScenery(
		scenery,
		"Europa",
		Vector3.new(220, 220, 220),
		CFrame.new(2000, 520, -3200),
		Color3.fromRGB(226, 222, 212),
		{ Shape = Enum.PartType.Ball }
	)
end

function Module.build(): Model
	local model = Instance.new("Model")
	model.Name = "PlaceholderMap"

	buildDeck(model)
	buildBarrier(model)
	buildRift(model)
	buildCore(model)
	buildBuilding(model)
	buildTycoon(model)
	buildAreas(model)
	buildSky(model)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(12, 1, 12)
	-- Inside the building, just behind the center doorway.
	spawn.CFrame = CFrame.new(0, 0.5, BUILDING_FRONT_Z - 20)
	spawn.Parent = model

	model.WorldPivot = CFrame.identity
	return model
end

-- Points along a rectangle around the deck, the given distance outside its edge.
local function ringPoints(offset: number): { Vector2 }
	local points: { Vector2 } = {}
	local minX = -DECK_HALF_WIDTH - offset
	local maxX = DECK_HALF_WIDTH + offset
	local minZ = DECK_BACK_Z - offset
	local maxZ = DECK_FRONT_Z + offset
	local corners = {
		Vector2.new(minX, minZ),
		Vector2.new(maxX, minZ),
		Vector2.new(maxX, maxZ),
		Vector2.new(minX, maxZ),
	}
	for index, from in corners do
		local to = corners[index % #corners + 1]
		local steps = math.max(1, math.floor((to - from).Magnitude / HILL_SPACING))
		for step = 0, steps - 1 do
			table.insert(points, from:Lerp(to, step / steps))
		end
	end
	return points
end

--[[
	Raises rolling hills of sulfur sandstone, dark rock, and basalt around the
	deck, with pale ammonia ice on the higher peaks. Terrain can't live in a
	map Model, so this runs once the placeholder map loads.
]]
function Module.buildTerrain(terrain: Terrain)
	terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(206, 138, 84))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(122, 70, 50))
	terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(92, 54, 44))
	terrain:SetMaterialColor(Enum.Material.Salt, Color3.fromRGB(238, 228, 208))

	local random = Random.new(7)
	for ringIndex, ring in HILL_RINGS do
		for _, point in ringPoints(ring.Offset) do
			local roll = math.noise(point.X / 140, point.Y / 140, ringIndex * 3.7)
			local radius = random:NextNumber(ring.MinRadius, ring.MaxRadius)
			local center = Vector3.new(point.X, ring.Y + roll * HILL_ROLL, point.Y)
			terrain:FillBall(center, radius, ring.Material)

			if roll > 0.15 and ringIndex > 1 then
				terrain:FillBall(
					center + Vector3.new(0, radius * 0.7, 0),
					radius * 0.4,
					Enum.Material.Salt
				)
			end
		end
	end
end

return Module
