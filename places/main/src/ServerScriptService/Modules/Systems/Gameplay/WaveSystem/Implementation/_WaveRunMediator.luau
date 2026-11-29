--!strict

const Players = game:GetService("Players")

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const ClassSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ClassSystem/SystemPackage/ClassSharedService"
)
const CombatServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/CombatSystem/SystemPackage/CombatServerService"
)
const TycoonServerService = require(
	"@game/ServerScriptService/Modules/Systems/Economy/TycoonSystem/SystemPackage/TycoonServerService"
)
const WalletServerService = require(
	"@game/ServerScriptService/Modules/Systems/Economy/WalletSystem/SystemPackage/WalletServerService"
)

const WaveServerService = require("../SystemPackage/WaveServerService")

-- A cleared wave pays every player an equal share. A lost run starts over
-- from nothing: starting cash, no droppers, and only starter weapons. Classes stay.

local Module = {}

local function resetLoadout(player: Player)
	CombatServerService:ClearWeapons(player)
	local className = ClassSharedService:GetClass(player)
	local info = if className then ClassCatalog.get(className) else nil
	if info then
		CombatServerService:GiveWeapon(player, info.StarterWeapon)
	end
end

function Module:Init()
	WaveServerService.WaveCleared:Connect(function(_wave, plan)
		WalletServerService:SplitEvenly(plan.Payout, Players:GetPlayers())
	end)

	WaveServerService.RunReset:Connect(function()
		WalletServerService:ResetAll()
		TycoonServerService:Reset()
		for _, player in Players:GetPlayers() do
			resetLoadout(player)
		end
	end)
end

return Module
