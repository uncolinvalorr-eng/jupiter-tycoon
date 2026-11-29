--!strict

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")

const EffectsClientService = require("../SystemPackage/EffectsClientService")

local Module = {}

local function findEffect(effectId: string): Instance?
	return ContentLibrary.find("VFX", { effectId })
end

function Module:Init()
	EffectsClientService:SetTemplateFinder(findEffect)
end

return Module
