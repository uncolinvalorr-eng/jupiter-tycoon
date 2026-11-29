--!strict

const ServerStorage = game:GetService("ServerStorage")

const MapServerService = require("../SystemPackage/MapServerService")

const PlaceholderMap = require("@self/_PlaceholderMap")

-- The map a server plays, first that exists of:
-- 1. the map in ServerStorage.Maps named by its "Selected" attribute,
-- 2. Workspace.Map, the main map you build and edit in Studio
--    (places/main/map/Map.rbxm in the repo),
-- 3. the first map in ServerStorage.Maps by name,
-- 4. a generated grey-box placeholder.

local Module = {}

local function getMapsFolder(): Instance?
	return ServerStorage:FindFirstChild("Maps")
end

local function findSelected(): Model?
	local maps = getMapsFolder()
	local selected = if maps then maps:GetAttribute("Selected") else nil
	if not maps or typeof(selected) ~= "string" then
		return nil
	end
	local map = maps:FindFirstChild(selected)
	if map and map:IsA("Model") then
		return map
	end
	warn(`ServerStorage.Maps has no Model named "{selected}"; playing another map`)
	return nil
end

local function findFirstStored(): Model?
	local maps = getMapsFolder()
	if not maps then
		return nil
	end
	local templates: { Model } = {}
	for _, child in maps:GetChildren() do
		if child:IsA("Model") then
			table.insert(templates, child)
		end
	end
	table.sort(templates, function(a, b)
		return a.Name < b.Name
	end)
	return templates[1]
end

function Module:Init()
	local workspaceMap = workspace:FindFirstChild("Map")
	local selected = findSelected()
	if selected then
		-- A selected map replaces the one in the Workspace.
		if workspaceMap then
			workspaceMap:Destroy()
		end
		MapServerService:Load(selected, workspace)
		return
	end

	if workspaceMap and workspaceMap:IsA("Model") then
		MapServerService:Use(workspaceMap)
		return
	end

	local stored = findFirstStored()
	if stored then
		MapServerService:Load(stored, workspace)
		return
	end

	MapServerService:Load(PlaceholderMap.build(), workspace)
	-- Filling terrain takes a moment and nothing needs the hills, so it runs
	-- after loading instead of holding up every other module's Init.
	task.defer(PlaceholderMap.buildTerrain, workspace.Terrain)
end

return Module
