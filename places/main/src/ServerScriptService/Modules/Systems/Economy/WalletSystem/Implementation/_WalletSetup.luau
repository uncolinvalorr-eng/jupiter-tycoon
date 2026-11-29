--!strict

const EconomyTuning = require("@game/ServerScriptService/Modules/Data/EconomyTuning")

const WalletServerService = require("../SystemPackage/WalletServerService")

local Module = {}

function Module:Init()
	WalletServerService:SetStartingCash(EconomyTuning.StartingCash)
end

return Module
