--!strict

const LevelTuning = require("@game/ServerScriptService/Modules/Data/LevelTuning")

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)

const LevelServerService = require("../SystemPackage/LevelServerService")

local Module = {}

function Module:Init()
	LevelServerService:SetTuning(LevelTuning)
	LevelServerService.LeveledUp:Connect(function(player)
		local character = player.Character
		if character then
			EffectsServerService:Play("LevelUp", character:GetPivot())
		end
	end)
end

return Module
