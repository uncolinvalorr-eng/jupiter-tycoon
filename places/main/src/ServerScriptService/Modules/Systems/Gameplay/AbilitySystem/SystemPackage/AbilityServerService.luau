--!strict

const Players = game:GetService("Players")

const AbilityNetwork = require("./AbilityNetwork")
const AbilitySharedService = require("./AbilitySharedService")
const AbilityTypes = require("./AbilityTypes")

-- Aim points farther than this from the player are refused, which also
-- catches infinity and NaN.
const MAX_AIM_DISTANCE = 1000

type AbilityConfig = AbilityTypes.AbilityConfig
type Handler = AbilityTypes.Handler

local Module = setmetatable({}, AbilitySharedService)

local handlers: { [string]: Handler } = {}

--[[
	Sets what an ability does, by ability id.
]]
function Module:RegisterHandler(abilityId: string, handler: Handler)
	handlers[abilityId] = handler
end

--[[
	Uses the player's ability, aimed at a point, and starts its cooldown.
	Fails without doing anything when the player has no ability, isn't
	alive, or it's still recharging.
]]
function Module:TryActivate(player: Player, aimPoint: Vector3): (boolean, string?)
	local config = AbilitySharedService:GetAbility(player)
	local handler = if config then handlers[config.Id] else nil
	if not config or not handler then
		return false, "NoAbility"
	end

	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if humanoid then humanoid.RootPart else nil
	if not humanoid or not root or humanoid.Health <= 0 then
		return false, "NotAlive"
	end
	-- not (x < max) also rejects NaN, which fails every comparison
	if not ((aimPoint - root.Position).Magnitude < MAX_AIM_DISTANCE) then
		return false, "BadAim"
	end

	local now = workspace:GetServerTimeNow()
	if now < AbilitySharedService:GetReadyAt(player) then
		return false, "Cooldown"
	end

	player:SetAttribute(AbilitySharedService.ReadyAtAttribute, now + config.Cooldown)
	task.spawn(handler, player, config, aimPoint)
	return true, nil
end

--[[
	Makes every player's ability ready at once, for a new run.
]]
function Module:ResetCooldowns()
	for _, player in Players:GetPlayers() do
		player:SetAttribute(AbilitySharedService.ReadyAtAttribute, 0)
	end
end

local function onActivate(player: Player, aimPoint: unknown)
	if typeof(aimPoint) ~= "Vector3" then
		return
	end
	Module:TryActivate(player, aimPoint)
end

function Module:Init()
	AbilityNetwork.Activate.OnServerEvent:Connect(onActivate)
end

return Module
