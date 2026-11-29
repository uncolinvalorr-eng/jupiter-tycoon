--!strict

const MapTypes = require("./MapTypes")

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

--[[
	Clones a map template under the parent, named "Map", and reads its
	markers. Errors listing every missing marker at once, so a builder can
	fix them all in one pass.
]]
function Module:Load(template: Model, parent: Instance): LoadedMap
	assert(loadedMap == nil, "A map is already loaded")

	local model = template:Clone()
	local problems: { string } = {}

	local core = findPart(model, "Core", problems)
	local rift = findPart(model, "Rift", problems)
	local tycoon = readTycoon(model, problems)

	if not core or not rift or not tycoon or #problems > 0 then
		model:Destroy()
		error(`Map "{template.Name}" is missing markers:\n{table.concat(problems, "\n")}`)
	end

	model.Name = "Map"
	model.Parent = parent

	local map: LoadedMap = {
		Model = model,
		Core = core,
		Rift = rift,
		Tycoon = tycoon,
	}
	loadedMap = map
	return map
end

function Module:GetMap(): LoadedMap
	assert(loadedMap, "No map is loaded yet. The map loads during Init, so read it in Start.")
	return loadedMap
end

return Module
