--!strict

const EffectsClientService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsClientService"
)

const AudioClientService = require("../SystemPackage/AudioClientService")

-- Every effect also plays the sound with the same id, where it happens.

local Module = {}

function Module:Init()
	EffectsClientService.Played:Connect(function(effectId, cframe)
		AudioClientService:PlaySound(effectId, cframe.Position)
	end)
end

return Module
