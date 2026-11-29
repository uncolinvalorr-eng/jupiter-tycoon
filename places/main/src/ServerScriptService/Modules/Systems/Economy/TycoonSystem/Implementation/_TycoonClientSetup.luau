--!strict

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")
const Placeholders = require("@game/ServerScriptService/Modules/Utilities/Placeholders")

const EffectsClientService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsClientService"
)

const TycoonClientService = require("../SystemPackage/TycoonClientService")

const FALLBACK_COLOR = Color3.fromRGB(255, 255, 255)

local Module = {}

local function buildDrop(duty: string): PVInstance
	local asset = ContentLibrary.find("Drops", { duty, "Default" })
	if asset and asset:IsA("PVInstance") then
		local visual = asset:Clone()
		local parts: { Instance } = visual:GetDescendants()
		table.insert(parts, visual)
		for _, part in parts do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
		return visual
	end

	local info = ClassCatalog.get(duty)
	return Placeholders.drop(if info then info.Color else FALLBACK_COLOR)
end

function Module:Init()
	TycoonClientService:SetDropBuilder(buildDrop)
	TycoonClientService:SetArrivalHandler(function(_duty, position)
		EffectsClientService:Play("Collect", CFrame.new(position))
	end)
end

return Module
