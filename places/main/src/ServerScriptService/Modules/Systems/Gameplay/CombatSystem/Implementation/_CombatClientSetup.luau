--!strict

const EffectsClientService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsClientService"
)

const CombatClientService = require("../SystemPackage/CombatClientService")

local Module = {}

function Module:Init()
	CombatClientService:SetEffects({
		Fired = function(origin)
			EffectsClientService:Play("Shoot", CFrame.new(origin))
		end,
		Tracer = function(origin, target)
			EffectsClientService:PlayTracer(origin, target)
		end,
		Hit = function(position)
			EffectsClientService:Play("Hit", CFrame.new(position))
		end,
	})
end

return Module
