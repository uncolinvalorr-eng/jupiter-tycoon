--!strict

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")
const Placeholders = require("@game/ServerScriptService/Modules/Utilities/Placeholders")

const CombatServerService = require("../SystemPackage/CombatServerService")

const PLACEHOLDER_COLOR = Color3.fromRGB(60, 60, 70)

local Module = {}

local function buildTool(weaponId: string): Tool
	local asset = ContentLibrary.find("Weapons", { weaponId })
	if asset and asset:IsA("Tool") then
		return asset:Clone()
	end
	return Placeholders.weapon(PLACEHOLDER_COLOR)
end

function Module:Init()
	CombatServerService:SetToolBuilder(buildTool)
end

return Module
