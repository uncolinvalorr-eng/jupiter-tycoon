--!strict

const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Each is a folder under ReplicatedStorage.Content (places/main/content in the repo).
export type Category =
	"Enemies"
	| "Weapons"
	| "Droppers"
	| "Upgraders"
	| "Drops"
	| "VFX"
	| "Sounds"
	| "Music"
	| "Avatars"
	| "Abilities"

local Module = {}

--[[
	Returns the folder ReplicatedStorage.Content.<category>, or nil when the
	game has none.
]]
function Module.getFolder(category: Category): Instance?
	local content = ReplicatedStorage:FindFirstChild("Content")
	return if content then content:FindFirstChild(category) else nil
end

--[[
	Returns the first asset in ReplicatedStorage.Content.<category> named by
	one of the given names, trying them in order, or nil when there is none.
	Callers clone what it returns and build a placeholder when it is nil, so
	the game runs before any art exists.
]]
function Module.find(category: Category, names: { string }): Instance?
	local folder = Module.getFolder(category)
	if not folder then
		return nil
	end

	for _, name in names do
		local asset = folder:FindFirstChild(name)
		if asset then
			return asset
		end
	end

	return nil
end

return Module
