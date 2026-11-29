--!strict

const MapTypes = require("./MapTypes")

type BuildingSpots = MapTypes.BuildingSpots
type LoadedMap = MapTypes.LoadedMap
type TycoonSpots = MapTypes.TycoonSpots

local Module = {}

local loadedMap: LoadedMap? = nil

local function hideMarker(part: BasePart)
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

local function findPart(parent: Instance, name: string, problems: { string }): BasePart?
	local part = parent:FindFirstChild(name)
	if part and part:IsA("BasePart") then
		return part
	end

	table.insert(problems, `{parent:GetFullName()}.{name} must be a BasePart`)
	return nil
end

-- Marker parts keyed by name, hidden, since they only mark where things go.
local function collectMarkers(container: Instance?): { [string]: BasePart }
	local markers: { [string]: BasePart } = {}
	if not container then
		return markers
	end
	for _, child in container:GetChildren() do
		if child:IsA("BasePart") then
			hideMarker(child)
			markers[child.Name] = child
		end
	end
	return markers
end

local function readTycoon(model: Model, problems: { string }): TycoonSpots?
	local tycoon = model:FindFirstChild("Tycoon")
	if not tycoon then
		table.insert(problems, `{model.Name}.Tycoon must be a Folder`)
		return nil
	end

	local conveyor = findPart(tycoon, "Conveyor", problems)
	local collector = findPart(tycoon, "Collector", problems)
	local items = collectMarkers(tycoon:FindFirstChild("Items"))
	if next(items) == nil then
		table.insert(problems, `{tycoon:GetFullName()}.Items needs parts named after item ids`)
	end
	if not conveyor or not collector then
		return nil
	end

	return {
		Conveyor = conveyor,
		Collector = collector,
		Items = items,
		Buttons = collectMarkers(tycoon:FindFirstChild("Buttons")),
	}
end

-- The building is optional, but once a map has one it needs all of its parts.
local function readBuilding(model: Model, problems: { string }): BuildingSpots?
	local building = model:FindFirstChild("Building")
	if not building then
		return nil
	end

	local interior = findPart(building, "Interior", problems)
	local exit = findPart(building, "Exit", problems)
	local doors: { BasePart } = {}
	local doorsFolder = building:FindFirstChild("Doors")
	if doorsFolder then
		for _, child in doorsFolder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(doors, child)
			end
		end
	end
	if #doors == 0 then
		table.insert(problems, `{building:GetFullName()}.Doors needs at least one door part`)
	end
	if not interior or not exit or #doors == 0 then
		return nil
	end

	hideMarker(interior)
	hideMarker(exit)
	return {
		Interior = interior,
		Exit = exit,
		Doors = doors,
	}
end

-- Terrain can't live in a Model, so a map carries its hills as a
-- TerrainRegion named "Terrain", with the voxel corner to paste it at in its
-- "Corner" attribute.
local function pasteTerrain(model: Model)
	local region = model:FindFirstChild("Terrain")
	if not region or not region:IsA("TerrainRegion") then
		return
	end
	local corner = region:GetAttribute("Corner")
	if typeof(corner) ~= "Vector3" then
		warn(`{region:GetFullName()} needs a Vector3 "Corner" attribute to know where to paste`)
		return
	end
	workspace.Terrain:PasteRegion(region, Vector3int16.new(corner.X, corner.Y, corner.Z), true)
end

local function readMap(model: Model): LoadedMap
	local problems: { string } = {}
	local core = findPart(model, "Core", problems)
	local rift = findPart(model, "Rift", problems)
	local tycoon = readTycoon(model, problems)
	local building = readBuilding(model, problems)
	if not core or not rift or not tycoon or #problems > 0 then
		error(`Map "{model.Name}" is missing markers:\n{table.concat(problems, "\n")}`)
	end

	pasteTerrain(model)
	return {
		Model = model,
		Core = core,
		Rift = rift,
		Tycoon = tycoon,
		Building = building,
	}
end

--[[
	Plays a map that's already in the world, such as the Workspace.Map a
	builder edits in Studio, reading its markers in place. Errors listing
	every missing marker at once, so a builder can fix them all in one pass.
]]
function Module:Use(model: Model): LoadedMap
	assert(loadedMap == nil, "A map is already loaded")
	local map = readMap(model)
	loadedMap = map
	return map
end

--[[
	Clones a map template under the parent, named "Map", and plays it as Use
	does.
]]
function Module:Load(template: Model, parent: Instance): LoadedMap
	assert(loadedMap == nil, "A map is already loaded")

	local model = template:Clone()
	local ok, result = pcall(readMap, model)
	if not ok then
		model:Destroy()
		error(result, 0)
	end

	model.Name = "Map"
	model.Parent = parent
	loadedMap = result
	return result
end

function Module:GetMap(): LoadedMap
	assert(loadedMap, "No map is loaded yet. The map loads during Init, so read it in Start.")
	return loadedMap
end

return Module
