--!strict

const PhysicsService = game:GetService("PhysicsService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const EnemyTypes = require("./EnemyTypes")

const COLLISION_GROUP = "Enemies"
const UPDATE_INTERVAL = 0.1
-- How often an enemy looks for the nearest player again.
const RETARGET_SECONDS = 0.5
-- A chased player keeps moving, so the chase is re-aimed often.
const CHASE_REISSUE_SECONDS = 0.25
-- Humanoid:MoveTo gives up after 8 seconds, so a walk to the core is asked again sooner.
const GOAL_REISSUE_SECONDS = 3
-- Enemies appear this far above the spawn area and drop onto the ground.
const SPAWN_HEIGHT = 3
const CORPSE_SECONDS = 2

type EnemyConfig = EnemyTypes.EnemyConfig

type Enemy = {
	Id: string,
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	Config: EnemyConfig,
	Target: Humanoid?,
	NextRetargetAt: number,
	NextMoveAt: number,
	NextAttackAt: number,
	LastAttacker: Player?,
}

local Module = {}

-- Fires with the enemy's model, its id, and the player who dealt the last hit.
Module.Died = Signal.new() :: Signal.Signal<Model, string, Player?>
-- Fires with the enemy's model and id once it is in the world.
Module.Spawned = Signal.new() :: Signal.Signal<Model, string>
-- Fires with the enemy's model and the player character it just hit.
Module.HitPlayer = Signal.new() :: Signal.Signal<Model, Model>

local configs: { [string]: EnemyConfig } = {}
local buildModel: (enemyId: string) -> Model = function(_enemyId)
	error("EnemyServerService needs SetModelBuilder before spawning")
end
local onAttackGoal: (enemy: Model, damage: number) -> () = function(_enemy, _damage) end
local spawnArea: BasePart? = nil
local goal: BasePart? = nil
local enemies: { [Model]: Enemy } = {}
local container: Folder? = nil
local random = Random.new()

local function getContainer(): Folder
	if container and container.Parent then
		return container
	end
	local folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	container = folder
	return folder
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Ground distance from a point to the nearest edge of a part's box, so big
-- cores are attacked from their surface rather than their center.
local function flatDistanceToPart(part: BasePart, position: Vector3): number
	local localPoint = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	local nearest = Vector3.new(
		math.clamp(localPoint.X, -half.X, half.X),
		math.clamp(localPoint.Y, -half.Y, half.Y),
		math.clamp(localPoint.Z, -half.Z, half.Z)
	)
	local offset = part.CFrame:VectorToWorldSpace(localPoint - nearest)
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

function Module:SetConfigs(enemyConfigs: { [string]: EnemyConfig })
	configs = enemyConfigs
end

--[[
	Sets how an enemy's model is made: a function returning a new Model with a
	Humanoid and a PrimaryPart (or HumanoidRootPart).
]]
function Module:SetModelBuilder(builder: (enemyId: string) -> Model)
	buildModel = builder
end

--[[
	Sets the area enemies come out of: each spawns at a random spot across
	the part's top, then drops to the ground.
]]
function Module:SetSpawnArea(area: BasePart)
	spawnArea = area
end

--[[
	Sets what enemies attack when no player is in reach. They walk straight
	at it and attack once within range of its surface.
]]
function Module:SetGoal(part: BasePart)
	goal = part
end

--[[
	Sets what happens each time an enemy attacks the goal.
]]
function Module:SetGoalAttackHandler(handler: (enemy: Model, damage: number) -> ())
	onAttackGoal = handler
end

local function pickSpawnPoint(): Vector3
	local area = spawnArea
	assert(area, "EnemyServerService needs SetSpawnArea before spawning")
	local half = area.Size / 2
	local offset = Vector3.new(
		random:NextNumber(-half.X, half.X),
		half.Y + SPAWN_HEIGHT,
		random:NextNumber(-half.Z, half.Z)
	)
	return area.CFrame:PointToWorldSpace(offset)
end

local function onDied(enemy: Enemy)
	if enemies[enemy.Model] == nil then
		return
	end
	enemies[enemy.Model] = nil
	-- The corpse lingers, but shots pass through it to the enemies behind.
	for _, descendant in enemy.Model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanQuery = false
		end
	end
	Module.Died:Fire(enemy.Model, enemy.Id, enemy.LastAttacker)
	task.delay(CORPSE_SECONDS, function()
		enemy.Model:Destroy()
	end)
end

-- An enemy can leave the world without dying, such as by falling off the deck,
-- where the engine destroys its parts. It stops counting as alive, or the wave
-- would wait for it forever.
local function onRootRemoved(enemy: Enemy)
	if enemies[enemy.Model] == nil or enemy.Root:IsDescendantOf(workspace) then
		return
	end
	enemies[enemy.Model] = nil
	enemy.Model:Destroy()
end

--[[
	Spawns an enemy in the spawn area. Its health is its configured maximum
	times the multiplier.
]]
function Module:Spawn(enemyId: string, healthMultiplier: number): Model
	local config = configs[enemyId]
	if not config then
		error(`No enemy config for "{enemyId}"`)
	end

	local model = buildModel(enemyId)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		model:Destroy()
		error(`Enemy model for "{enemyId}" needs a Humanoid and a PrimaryPart or HumanoidRootPart`)
	end

	local health = math.max(1, math.floor(config.MaxHealth * healthMultiplier))
	humanoid.MaxHealth = health
	humanoid.Health = health
	humanoid.WalkSpeed = config.WalkSpeed
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CollisionGroup = COLLISION_GROUP
		end
	end

	local spawnPoint = pickSpawnPoint()
	local goalPart = goal
	local facing = if goalPart
		then Vector3.new(goalPart.Position.X, spawnPoint.Y, goalPart.Position.Z)
		else spawnPoint + Vector3.zAxis
	model:PivotTo(CFrame.lookAt(spawnPoint, facing))
	model.Name = enemyId
	model.Parent = getContainer()
	root:SetNetworkOwner(nil)

	local enemy: Enemy = {
		Id = enemyId,
		Model = model,
		Humanoid = humanoid,
		Root = root,
		Config = config,
		Target = nil,
		NextRetargetAt = 0,
		NextMoveAt = 0,
		NextAttackAt = 0,
		LastAttacker = nil,
	}
	enemies[model] = enemy
	humanoid.Died:Once(function()
		onDied(enemy)
	end)
	root.AncestryChanged:Connect(function()
		onRootRemoved(enemy)
	end)

	Module.Spawned:Fire(model, enemyId)
	return model
end

--[[
	Returns the living enemy that the part belongs to, or nil.
]]
function Module:FindEnemy(part: Instance): Model?
	local ancestor = part:FindFirstAncestorOfClass("Model")
	while ancestor do
		if enemies[ancestor] then
			return ancestor
		end
		ancestor = ancestor:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Module:Damage(model: Model, amount: number, attacker: Player?)
	local enemy = enemies[model]
	if not enemy then
		return
	end
	enemy.LastAttacker = attacker
	enemy.Humanoid:TakeDamage(amount)
end

--[[
	Every living enemy whose root is within the radius of the position,
	nearest first.
]]
function Module:GetEnemiesInRadius(position: Vector3, radius: number): { Model }
	local found: { { Model: Model, Distance: number } } = {}
	for model, enemy in enemies do
		local distance = (enemy.Root.Position - position).Magnitude
		if distance <= radius and enemy.Humanoid.Health > 0 then
			table.insert(found, { Model = model, Distance = distance })
		end
	end
	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)

	local models: { Model } = {}
	for _, entry in found do
		table.insert(models, entry.Model)
	end
	return models
end

function Module:GetCount(): number
	local count = 0
	for _ in enemies do
		count += 1
	end
	return count
end

function Module:ClearAll()
	for model in enemies do
		model:Destroy()
	end
	table.clear(enemies)
end

local function getRoot(humanoid: Humanoid): BasePart?
	local root = humanoid.RootPart
	return if root and root.Parent then root else nil
end

-- The living player character nearest to the position, within range.
local function findNearestPlayer(position: Vector3, range: number): Humanoid?
	local nearest: Humanoid? = nil
	local nearestDistance = range
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if humanoid then getRoot(humanoid) else nil
		if not humanoid or not root or humanoid.Health <= 0 then
			continue
		end
		local distance = flatDistance(root.Position, position)
		if distance <= nearestDistance then
			nearest = humanoid
			nearestDistance = distance
		end
	end
	return nearest
end

local function attack(enemy: Enemy, now: number, hit: () -> ())
	-- Standing still while attacking keeps the enemy from shoving into its target.
	enemy.Humanoid:MoveTo(enemy.Root.Position)
	enemy.NextMoveAt = 0
	if now >= enemy.NextAttackAt then
		enemy.NextAttackAt = now + enemy.Config.AttackInterval
		hit()
	end
end

local function updateEnemy(enemy: Enemy, now: number)
	local position = enemy.Root.Position
	if now >= enemy.NextRetargetAt then
		enemy.NextRetargetAt = now + RETARGET_SECONDS
		enemy.Target = findNearestPlayer(position, enemy.Config.AggroRange)
	end

	local target = enemy.Target
	local targetRoot = if target and target.Health > 0 then getRoot(target) else nil
	if target and targetRoot then
		if flatDistance(targetRoot.Position, position) <= enemy.Config.AttackRange then
			attack(enemy, now, function()
				target:TakeDamage(enemy.Config.PlayerDamage)
				local character = target.Parent
				if character and character:IsA("Model") then
					Module.HitPlayer:Fire(enemy.Model, character)
				end
			end)
		elseif now >= enemy.NextMoveAt then
			enemy.NextMoveAt = now + CHASE_REISSUE_SECONDS
			enemy.Humanoid:MoveTo(targetRoot.Position)
		end
		return
	end

	local goalPart = goal
	if not goalPart then
		return
	end
	if flatDistanceToPart(goalPart, position) <= enemy.Config.AttackRange then
		attack(enemy, now, function()
			onAttackGoal(enemy.Model, enemy.Config.CoreDamage)
		end)
	elseif now >= enemy.NextMoveAt then
		enemy.NextMoveAt = now + GOAL_REISSUE_SECONDS
		enemy.Humanoid:MoveTo(goalPart.Position)
	end
end

function Module:Init()
	PhysicsService:RegisterCollisionGroup(COLLISION_GROUP)
	-- Enemies pass through each other so a horde never jams up.
	PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP, COLLISION_GROUP, false)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed < UPDATE_INTERVAL then
			return
		end
		elapsed = 0

		local now = os.clock()
		for _, enemy in enemies do
			updateEnemy(enemy, now)
		end
	end)
end

return Module
