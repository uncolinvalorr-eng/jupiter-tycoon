--!strict

const ServerStorage = game:GetService("ServerStorage")

const MapServerService = require("../SystemPackage/MapServerService")

const PlaceholderMap = require("@self/_PlaceholderMap")

local Module = {}

-- ServerStorage.Maps can name the map to play in its "Selected" attribute.
-- Without one, the first map by name plays, and with no maps the placeholder does.
local function chooseTemplate(): Model
	local maps = ServerStorage:FindFirstChild("Maps")
	if not maps then
		return PlaceholderMap.build()
	end

	local selected = maps:GetAttribute("Selected")
	if typeof(selected) == "string" then
		local map = maps:FindFirstChild(selected)
		if map and map:IsA("Model") then
			return map
		end
		warn(`ServerStorage.Maps has no Model named "{selected}"; playing another map`)
	end

	local templates: { Model } = {}
	for _, child in maps:GetChildren() do
		if child:IsA("Model") then
			table.insert(templates, child)
		end
	end
	if #templates == 0 then
		return PlaceholderMap.build()
	end

	table.sort(templates, function(a, b)
		return a.Name < b.Name
	end)
	return templates[1]
end

function Module:Init()
	MapServerService:Load(chooseTemplate(), workspace)
end

return Module
