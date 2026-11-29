--!strict

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")
const Placeholders = require("@game/ServerScriptService/Modules/Utilities/Placeholders")
const TycoonCatalog = require("@game/ServerScriptService/Modules/Data/TycoonCatalog")

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)
const MapServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/MapSystem/SystemPackage/MapServerService"
)

const TycoonServerService = require("../SystemPackage/TycoonServerService")
const TycoonTypes = require("../SystemPackage/TycoonTypes")

const FALLBACK_COLOR = Color3.fromRGB(200, 200, 200)

type ItemConfig = TycoonTypes.ItemConfig

local Module = {}

local function dutyColor(duty: string): Color3
	local info = ClassCatalog.get(duty)
	return if info then info.Color else FALLBACK_COLOR
end

-- A dropper's tier counts its duty's droppers in catalog order, so the
-- placeholder for each later dropper stands taller.
local function getDropperTier(itemId: string, duty: string): number
	local tier = 0
	for _, item in TycoonCatalog.Items do
		if item.Kind == "Dropper" and item.Duty == duty then
			tier += 1
			if item.Id == itemId then
				return tier
			end
		end
	end
	return 1
end

local function buildModel(config: ItemConfig, spot: BasePart): Model
	if config.Kind == "Dropper" then
		local asset = ContentLibrary.find("Droppers", { config.Id, config.Duty })
		if asset and asset:IsA("Model") then
			return asset:Clone()
		end
		return Placeholders.dropper(dutyColor(config.Duty), getDropperTier(config.Id, config.Duty))
	end

	local asset = ContentLibrary.find("Upgraders", { config.Id, "Default" })
	if asset and asset:IsA("Model") then
		return asset:Clone()
	end
	return Placeholders.upgrader(dutyColor(config.Duty), spot.Size.X)
end

function Module:Init()
	local colors = {}
	for _, className in ClassCatalog.Order do
		colors[className] = dutyColor(className)
	end
	TycoonServerService:SetDutyColors(colors)
	TycoonServerService:SetModelBuilder(buildModel)
	TycoonServerService:SetConveyorSpeed(TycoonCatalog.ConveyorSpeed)
	TycoonServerService.Purchased:Connect(function(_player, _itemId, cframe)
		EffectsServerService:Play("Purchase", cframe)
	end)
end

function Module:Start()
	local spots = MapServerService:GetMap().Tycoon
	TycoonServerService:SetConveyor(spots.Conveyor, spots.Collector)

	local missing = {}
	for _, item in TycoonCatalog.Items do
		local spot = spots.Items[item.Id]
		if spot then
			TycoonServerService:AddItem(item, spot, spots.Buttons[item.Id])
		else
			table.insert(missing, item.Id)
		end
	end
	if #missing > 0 then
		local list = table.concat(missing, ", ")
		warn(`The map has no Tycoon.Items spot for these items, so they can't be bought: {list}`)
	end
end

return Module
