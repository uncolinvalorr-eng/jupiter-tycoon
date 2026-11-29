--!strict

const Players = game:GetService("Players")

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")
const Placeholders = require("@game/ServerScriptService/Modules/Utilities/Placeholders")

const EffectsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/EffectsSystem/SystemPackage/EffectsServerService"
)
const EnemyServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/EnemySystem/SystemPackage/EnemyServerService"
)
const WaveServerService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveServerService"
)

const AbilityServerService = require("../SystemPackage/AbilityServerService")
const AbilityTypes = require("../SystemPackage/AbilityTypes")

-- What each class ability does. Every number comes from Data/AbilityCatalog.

-- The search for ground starts this far above a point, low enough to stay
-- under a roof, and looks this far down.
const GROUND_SEARCH_START = 3
const GROUND_SEARCH = 60
-- How far in front of the Engineer a turret lands.
const TURRET_DISTANCE = 6
const TURRET_COLOR = Color3.fromRGB(62, 122, 204)

type AbilityConfig = AbilityTypes.AbilityConfig

local Module = {}

local turrets: { [Model]: true? } = {}
local turretFolder: Folder? = nil

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return if humanoid and humanoid.Health > 0 then humanoid.RootPart else nil
end

local function param(config: AbilityConfig, name: string): number
	local value = config.Params[name]
	if value == nil then
		error(`Ability "{config.Id}" is missing its {name} param in AbilityCatalog`)
	end
	return value
end

-- The ground under a point, ignoring characters and enemies.
local function groundBelow(point: Vector3): Vector3
	local exclude: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(exclude, enemies)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude

	local start = point + Vector3.new(0, GROUND_SEARCH_START, 0)
	local result = workspace:Raycast(start, Vector3.new(0, -GROUND_SEARCH, 0), params)
	return if result then result.Position else point
end

local function damageAround(player: Player, center: Vector3, radius: number, damage: number)
	for _, enemy in EnemyServerService:GetEnemiesInRadius(center, radius) do
		EnemyServerService:Damage(enemy, damage, player)
	end
end

local function shockwave(player: Player, config: AbilityConfig, _aimPoint: Vector3)
	local root = getRoot(player)
	if not root then
		return
	end
	EffectsServerService:Play("Shockwave", root.CFrame)
	damageAround(player, root.Position, param(config, "Radius"), param(config, "Damage"))
end

local function nanoBurst(player: Player, config: AbilityConfig, _aimPoint: Vector3)
	local root = getRoot(player)
	if not root then
		return
	end
	EffectsServerService:Play("NanoBurst", root.CFrame)

	local radius = param(config, "Radius")
	local fraction = param(config, "HealFraction")
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local otherRoot = if humanoid then humanoid.RootPart else nil
		if
			humanoid
			and otherRoot
			and humanoid.Health > 0
			and (otherRoot.Position - root.Position).Magnitude <= radius
		then
			humanoid.Health =
				math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * fraction)
		end
	end
end

local function seismicCharge(player: Player, config: AbilityConfig, aimPoint: Vector3)
	local root = getRoot(player)
	if not root then
		return
	end

	-- The charge lands where the player aimed, but no farther than its range.
	local offset = aimPoint - root.Position
	local reach = math.min(offset.Magnitude, param(config, "Range"))
	local target = if offset.Magnitude > 0.1
		then root.Position + offset.Unit * reach
		else root.Position
	local ground = groundBelow(target)

	EffectsServerService:Play("ChargeArmed", CFrame.new(ground))
	task.wait(param(config, "Fuse"))
	EffectsServerService:Play("SeismicBlast", CFrame.new(ground))
	damageAround(player, ground, param(config, "Radius"), param(config, "Damage"))
end

local function buildTurret(): Model
	local asset = ContentLibrary.find("Abilities", { "SentryTurret" })
	if asset and asset:IsA("Model") then
		local model = asset:Clone()
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
			end
		end
		return model
	end
	return Placeholders.turret(TURRET_COLOR)
end

local function getTurretFolder(): Folder
	if turretFolder and turretFolder.Parent then
		return turretFolder
	end
	local folder = Instance.new("Folder")
	folder.Name = "Turrets"
	folder.Parent = workspace
	turretFolder = folder
	return folder
end

local function muzzlePosition(turret: Model): Vector3
	local muzzle = turret:FindFirstChild("Muzzle", true)
	if muzzle and muzzle:IsA("Attachment") then
		return muzzle.WorldPosition
	end
	return turret:GetPivot().Position + Vector3.new(0, 3, 0)
end

local function sentryTurret(player: Player, config: AbilityConfig, _aimPoint: Vector3)
	local root = getRoot(player)
	if not root then
		return
	end

	local base = groundBelow((root.CFrame * CFrame.new(0, 0, -TURRET_DISTANCE)).Position)
	local facing = root.CFrame.LookVector
	local turret = buildTurret()
	turret:PivotTo(CFrame.lookAt(base, base + Vector3.new(facing.X, 0, facing.Z)))
	turret.Parent = getTurretFolder()
	turrets[turret] = true
	EffectsServerService:Play("TurretDeploy", turret:GetPivot())

	local range = param(config, "Range")
	local damage = param(config, "Damage")
	local interval = 1 / param(config, "FireRate")
	local endsAt = os.clock() + param(config, "Duration")
	while os.clock() < endsAt and turret.Parent do
		local target = EnemyServerService:GetEnemiesInRadius(base, range)[1]
		if target then
			local targetPosition = (target.PrimaryPart or target):GetPivot().Position
			turret:PivotTo(
				CFrame.lookAt(base, Vector3.new(targetPosition.X, base.Y, targetPosition.Z))
			)
			local muzzle = muzzlePosition(turret)
			EnemyServerService:Damage(target, damage, player)
			EffectsServerService:PlayTracer(muzzle, targetPosition)
			EffectsServerService:Play("TurretShot", CFrame.new(muzzle))
		end
		task.wait(interval)
	end

	turrets[turret] = nil
	turret:Destroy()
end

function Module:Init()
	AbilityServerService:RegisterHandler("Shockwave", shockwave)
	AbilityServerService:RegisterHandler("NanoBurst", nanoBurst)
	AbilityServerService:RegisterHandler("SeismicCharge", seismicCharge)
	AbilityServerService:RegisterHandler("SentryTurret", sentryTurret)

	-- A lost run starts over: abilities ready, turrets gone.
	WaveServerService.RunReset:Connect(function()
		AbilityServerService:ResetCooldowns()
		for turret in turrets do
			turret:Destroy()
		end
		table.clear(turrets)
	end)
end

return Module
