--!strict

const ClassServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassServerService"
)
const WalletServerService = require(
	"@game/ServerScriptService/Modules/Systems/Economy/WalletSystem/SystemPackage/WalletServerService"
)

const TycoonServerService = require("../SystemPackage/TycoonServerService")

-- Each tycoon item belongs to a duty: whoever holds that duty buys it from
-- their own wallet, and its dropper pays into that wallet.

local Module = {}

function Module:Init()
	TycoonServerService:SetOwnerResolver(function(duty)
		return ClassServerService:GetDutyHolder(duty)
	end)
	TycoonServerService:SetEconomy({
		TrySpend = function(player, amount)
			return WalletServerService:TrySpend(player, amount)
		end,
		Credit = function(player, amount)
			WalletServerService:Add(player, amount)
		end,
	})
end

return Module
