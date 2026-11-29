--!strict

const Players = game:GetService("Players")

const CombatNetwork = require("./CombatNetwork")
const CombatSharedService = require("./CombatSharedService")
const CombatTypes = require("./CombatTypes")

-- Accepts a shot up to this fraction of the fire interval early, because
-- network jitter bunches up remote events the client sent evenly.
const FIRE_JITTER_ALLOWANCE = 0.2
-- Rejects aim points farther than this from the shooter, which also catches infinity.
const MAX_AIM_DISTANCE = 5000

type WeaponConfig = CombatTypes.WeaponConfig

type WeaponState = {
	Ammo: number,
	IsReloading: boolean,
	ReloadToken: number,
	NextShotAt: number,
}

type Loadout = {
	Owned: { string },
	States: { [string]: WeaponState },
}

export type Targeting = {
	-- Returns the target a hit part belongs to, or nil when it isn't one.
	Resolve: (part: BasePart) -> Model?,
	Damage: (target: Model, amount: number, attacker: Player) -> (),
}

local Module = setmetatable({}, CombatSharedService)

local loadouts: { [Player]: Loadout } = {}
local watched: { [Player]: true? } = {}
local buildTool: (weaponId: string) -> Tool = function(_weaponId)
	error("CombatServerService needs SetToolBuilder before giving weapons")
end
local targeting: Targeting = {
	Resolve = function()
		return nil
	end,
	Damage = function() end,
}
local random = Random.new()

--[[
	Sets how a weapon's Tool is made: a function returning a new Tool with a
	Handle.
]]
function Module:SetToolBuilder(builder: (weaponId: string) -> Tool)
	buildTool = builder
end

--[[
	Sets what shots can hit and how hits deal damage. Players are never hit.
]]
function Module:SetTargeting(newTargeting: Targeting)
	targeting = newTargeting
end

local function getLoadout(player: Player): Loadout
	local loadout = loadouts[player]
	if not loadout then
		loadout = { Owned = {}, States = {} }
		loadouts[player] = loadout
	end
	return loadout
end

local function forEachToolIn(container: Instance?, weaponId: string, callback: (tool: Tool) -> ())
	if not container then
		return
	end
	for _, child in container:GetChildren() do
		if child:IsA("Tool") and CombatSharedService:GetWeaponId(child) == weaponId then
			callback(child)
		end
	end
end

-- Calls back for the weapon's Tools in the player's backpack and in their hand.
local function forEachTool(player: Player, weaponId: string, callback: (tool: Tool) -> ())
	forEachToolIn(player:FindFirstChildOfClass("Backpack"), weaponId, callback)
	forEachToolIn(player.Character, weaponId, callback)
end

local function setToolAttribute(player: Player, weaponId: string, name: string, value: any)
	forEachTool(player, weaponId, function(tool)
		tool:SetAttribute(name, value)
	end)
end

local function giveTool(player: Player, weaponId: string, state: WeaponState)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local config = CombatSharedService:GetWeapon(weaponId)
	if not backpack or not config then
		return
	end

	local tool = buildTool(weaponId)
	tool.Name = config.DisplayName
	tool.CanBeDropped = false
	tool:SetAttribute(CombatSharedService.WeaponIdAttribute, weaponId)
	tool:SetAttribute(CombatSharedService.AmmoAttribute, state.Ammo)
	tool:SetAttribute(CombatSharedService.ReloadingAttribute, state.IsReloading)
	tool.Parent = backpack
end

--[[
	Adds a weapon to the player's loadout and puts its Tool in their
	backpack. The loadout lasts through respawns until ClearWeapons.
]]
function Module:GiveWeapon(player: Player, weaponId: string)
	local config = CombatSharedService:GetEffectiveWeapon(player, weaponId)
	if not config then
		error(`No weapon config for "{weaponId}"`)
	end

	local loadout = getLoadout(player)
	if table.find(loadout.Owned, weaponId) then
		return
	end

	local state: WeaponState = {
		Ammo = config.MagazineSize,
		IsReloading = false,
		ReloadToken = 0,
		NextShotAt = 0,
	}
	table.insert(loadout.Owned, weaponId)
	loadout.States[weaponId] = state
	giveTool(player, weaponId, state)
end

function Module:ClearWeapons(player: Player)
	local loadout = loadouts[player]
	if not loadout then
		return
	end
	for _, weaponId in loadout.Owned do
		forEachTool(player, weaponId, function(tool)
			tool:Destroy()
		end)
	end
	loadouts[player] = nil
end

function Module:GetOwnedWeapons(player: Player): { string }
	local loadout = loadouts[player]
	return if loadout then table.clone(loadout.Owned) else {}
end

local function startReload(
	player: Player,
	weaponId: string,
	state: WeaponState,
	config: WeaponConfig
)
	if state.IsReloading or state.Ammo >= config.MagazineSize then
		return
	end

	state.IsReloading = true
	state.ReloadToken += 1
	local token = state.ReloadToken
	setToolAttribute(player, weaponId, CombatSharedService.ReloadingAttribute, true)

	task.delay(config.ReloadTime, function()
		if state.ReloadToken ~= token or not loadouts[player] then
			return
		end
		state.IsReloading = false
		state.Ammo = config.MagazineSize
		setToolAttribute(player, weaponId, CombatSharedService.AmmoAttribute, state.Ammo)
		setToolAttribute(player, weaponId, CombatSharedService.ReloadingAttribute, false)
	end)
end

-- The equipped weapon, if the player is alive, holds one, and owns it.
local function getEquipped(player: Player): (string?, WeaponState?, WeaponConfig?)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local tool = if character then character:FindFirstChildOfClass("Tool") else nil
	local loadout = loadouts[player]
	if not humanoid or humanoid.Health <= 0 or not tool or not loadout then
		return nil, nil, nil
	end

	local weaponId = CombatSharedService:GetWeaponId(tool)
	if not weaponId then
		return nil, nil, nil
	end
	return weaponId,
		loadout.States[weaponId],
		CombatSharedService:GetEffectiveWeapon(player, weaponId)
end

local function spreadDirection(direction: Vector3, spreadDegrees: number): Vector3
	if spreadDegrees <= 0 then
		return direction
	end
	-- The square root spreads pellets evenly over the cone instead of bunching them at its center.
	local angle = math.rad(spreadDegrees) * math.sqrt(random:NextNumber())
	local roll = random:NextNumber() * 2 * math.pi
	local aim = CFrame.lookAt(Vector3.zero, direction)
		* CFrame.Angles(0, 0, roll)
		* CFrame.Angles(angle, 0, 0)
	return aim.LookVector
end

local function getCharacters(): { Instance }
	local characters = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	return characters
end

local function onFire(player: Player, aimTarget: unknown)
	if typeof(aimTarget) ~= "Vector3" then
		return
	end

	local weaponId, state, config = getEquipped(player)
	local head = if player.Character then player.Character:FindFirstChild("Head") else nil
	if not weaponId or not state or not config or not head or not head:IsA("BasePart") then
		return
	end

	local origin = head.Position
	local aim = aimTarget - origin
	-- not (x < max) also rejects NaN, which fails every comparison
	if not (aim.Magnitude < MAX_AIM_DISTANCE) or aim.Magnitude < 0.1 then
		return
	end

	local now = os.clock()
	local interval = 1 / config.FireRate
	if state.IsReloading or now < state.NextShotAt - interval * FIRE_JITTER_ALLOWANCE then
		return
	end
	if state.Ammo <= 0 then
		startReload(player, weaponId, state, config)
		return
	end

	-- The schedule advances a full interval from the later of the slot and now,
	-- so early shots borrow from the next slot and the rate never exceeds FireRate.
	state.NextShotAt = math.max(state.NextShotAt, now) + interval
	state.Ammo -= 1
	setToolAttribute(player, weaponId, CombatSharedService.AmmoAttribute, state.Ammo)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = getCharacters()

	local damageByTarget: { [Model]: number } = {}
	local endPoints: { Vector3 } = {}
	local hitPoints: { Vector3 } = {}
	for _ = 1, config.Pellets do
		local direction = spreadDirection(aim.Unit, config.Spread) * config.Range
		local result = workspace:Raycast(origin, direction, params)
		if not result then
			table.insert(endPoints, origin + direction)
			continue
		end

		table.insert(endPoints, result.Position)
		table.insert(hitPoints, result.Position)
		local target = targeting.Resolve(result.Instance)
		if target then
			damageByTarget[target] = (damageByTarget[target] or 0) + config.Damage
		end
	end

	for target, damage in damageByTarget do
		targeting.Damage(target, damage, player)
	end
	CombatNetwork.Shot:FireAllClients(player, endPoints, hitPoints)

	if state.Ammo <= 0 then
		startReload(player, weaponId, state, config)
	end
end

local function onReload(player: Player)
	local weaponId, state, config = getEquipped(player)
	if weaponId and state and config then
		startReload(player, weaponId, state, config)
	end
end

-- A respawn empties the backpack, so the loadout's Tools are made again.
local function onCharacterAdded(player: Player)
	local loadout = loadouts[player]
	if not loadout then
		return
	end
	for _, weaponId in loadout.Owned do
		giveTool(player, weaponId, loadout.States[weaponId])
	end
end

local function onPlayerAdded(player: Player)
	-- Init connects PlayerAdded and Start walks existing players, so a player
	-- who joins in between reaches here twice.
	if watched[player] then
		return
	end
	watched[player] = true
	player.CharacterAdded:Connect(function()
		onCharacterAdded(player)
	end)
end

function Module:Init()
	CombatNetwork.Fire.OnServerEvent:Connect(onFire)
	CombatNetwork.Reload.OnServerEvent:Connect(onReload)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		loadouts[player] = nil
		watched[player] = nil
	end)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
