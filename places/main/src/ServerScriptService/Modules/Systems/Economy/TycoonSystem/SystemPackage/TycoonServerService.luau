--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const TycoonNetwork = require("./TycoonNetwork")
const TycoonTypes = require("./TycoonTypes")

const UPDATE_INTERVAL = 0.1
const BUTTON_SIZE = Vector3.new(5, 0.4, 5)
const BUTTON_TOUCH_COOLDOWN = 1
const FALL_SECONDS = 0.4
-- How far above a surface a drop rides, so it sits on top instead of inside it.
const RIDE_HEIGHT = 0.6
const DEFAULT_DUTY_COLOR = Color3.fromRGB(200, 200, 200)

type DropEvent = TycoonTypes.DropEvent
type Economy = TycoonTypes.Economy
type ItemConfig = TycoonTypes.ItemConfig

type Route = {
	Points: { Vector3 },
	Duration: number,
	-- Where the drop lands, measured along the conveyor's flow.
	LandingPosition: number,
}

type Item = {
	Config: ItemConfig,
	Spot: BasePart,
	ButtonSpot: BasePart,
	IsOwned: boolean,
	Model: Model?,
	Button: BasePart?,
	Route: Route?,
	NextDropAt: number,
	-- Where the item stands, measured along the conveyor's flow.
	FlowPosition: number,
}

local Module = {}

-- Fires with the buyer, the item's id, and where the item stands.
Module.Purchased = Signal.new() :: Signal.Signal<Player, string, CFrame>

local items: { [string]: Item } = {}
local itemOrder: { string } = {}
local conveyor: BasePart? = nil
local collector: BasePart? = nil
-- Unit vector along the conveyor, pointing toward the collector.
local flowDirection = Vector3.xAxis
local resolveOwner: (duty: string) -> Player? = function(_duty)
	return nil
end
local economy: Economy? = nil
local buildModel: (config: ItemConfig, spot: BasePart) -> Model = function(_config, _spot)
	error("TycoonServerService needs SetModelBuilder before an item is bought")
end
local dutyColors: { [string]: Color3 } = {}
local conveyorSpeed = 10
-- Bumped by Reset, so drops still riding when a run ends never pay out.
local generation = 0
local lastTouchAt: { [Player]: number? } = {}
local container: Folder? = nil

local function getContainer(): Folder
	if container and container.Parent then
		return container
	end
	local folder = Instance.new("Folder")
	folder.Name = "Tycoon"
	folder.Parent = workspace
	container = folder
	return folder
end

local function getEconomy(): Economy
	assert(economy, "TycoonServerService needs SetEconomy before an item is bought")
	return economy
end

local function getConveyor(): (BasePart, BasePart)
	assert(conveyor and collector, "TycoonServerService needs SetConveyor first")
	return conveyor, collector
end

local function flowPosition(point: Vector3): number
	local conveyorPart = getConveyor()
	return (point - conveyorPart.Position):Dot(flowDirection)
end

--[[
	Sets the one conveyor every drop rides, and the collector at its end
	where drops pay out. Call before AddItem.
]]
function Module:SetConveyor(conveyorPart: BasePart, collectorPart: BasePart)
	conveyor = conveyorPart
	collector = collectorPart
	-- The conveyor runs along its longer side, toward whichever end the collector is at.
	local axis = if conveyorPart.Size.X >= conveyorPart.Size.Z
		then conveyorPart.CFrame.RightVector
		else conveyorPart.CFrame.LookVector
	local toCollector = collectorPart.Position - conveyorPart.Position
	flowDirection = if axis:Dot(toCollector) >= 0 then axis else -axis
end

--[[
	Sets who holds each duty right now: the player who may buy that duty's
	items and earns its droppers' income, or nil when nobody does.
]]
function Module:SetOwnerResolver(resolver: (duty: string) -> Player?)
	resolveOwner = resolver
end

function Module:SetEconomy(newEconomy: Economy)
	economy = newEconomy
end

--[[
	Sets how an item's model is made: a function returning a new Model whose
	pivot is its bottom center. A dropper's drops appear at an Attachment
	named DropPoint anywhere inside it.
]]
function Module:SetModelBuilder(builder: (config: ItemConfig, spot: BasePart) -> Model)
	buildModel = builder
end

--[[
	Sets the color of each duty's buy buttons, keyed by duty.
]]
function Module:SetDutyColors(colors: { [string]: Color3 })
	dutyColors = colors
end

--[[
	Sets how fast drops ride the conveyor, in studs per second. Slower drops
	take longer to pay but earn the same.
]]
function Module:SetConveyorSpeed(studsPerSecond: number)
	assert(studsPerSecond > 0, "Conveyor speed must be positive")
	conveyorSpeed = studsPerSecond
end

-- The point on the part's top face nearest to the given point, raised to ride height.
local function topSurfacePoint(part: BasePart, worldPoint: Vector3): Vector3
	local localPoint = part.CFrame:PointToObjectSpace(worldPoint)
	local half = part.Size / 2
	local onTop = Vector3.new(
		math.clamp(localPoint.X, -half.X, half.X),
		half.Y + RIDE_HEIGHT,
		math.clamp(localPoint.Z, -half.Z, half.Z)
	)
	return part.CFrame:PointToWorldSpace(onTop)
end

local function buildRoute(model: Model, spot: BasePart): Route
	local conveyorPart, collectorPart = getConveyor()
	local dropPoint = model:FindFirstChild("DropPoint", true)
	local start = if dropPoint and dropPoint:IsA("Attachment")
		then dropPoint.WorldPosition
		else spot.Position + Vector3.new(0, 4, 0)

	local landing = topSurfacePoint(conveyorPart, start)
	local conveyorEnd = topSurfacePoint(conveyorPart, collectorPart.Position)
	local finish = collectorPart.Position
	local rideLength = (conveyorEnd - landing).Magnitude + (finish - conveyorEnd).Magnitude

	return {
		Points = { start, landing, conveyorEnd, finish },
		Duration = FALL_SECONDS + rideLength / conveyorSpeed,
		LandingPosition = flowPosition(landing),
	}
end

-- The product of every owned upgrader a drop landing here rides through.
local function getMultiplier(landingPosition: number): number
	local multiplier = 1
	for _, itemId in itemOrder do
		local item = items[itemId]
		local config = item.Config
		if item.IsOwned and config.Kind == "Upgrader" and item.FlowPosition >= landingPosition then
			multiplier *= config.Multiplier
		end
	end
	return multiplier
end

local function isUnlocked(item: Item): boolean
	local requires = item.Config.Requires
	if not requires then
		return true
	end
	local required = items[requires]
	return required ~= nil and required.IsOwned
end

local function placeModel(item: Item)
	local model = buildModel(item.Config, item.Spot)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	model:PivotTo(item.Spot.CFrame * CFrame.new(0, -item.Spot.Size.Y / 2, 0))
	model.Parent = getContainer()
	item.Model = model

	local config = item.Config
	if config.Kind == "Dropper" then
		item.Route = buildRoute(model, item.Spot)
		item.NextDropAt = os.clock() + config.Interval
	end
end

local refreshButtons: () -> ()

--[[
	Buys an item for the player. Fails without changing anything when the
	item is owned or still locked, the player doesn't hold its duty, or they
	can't afford it.
]]
function Module:TryPurchase(player: Player, itemId: string): (boolean, string?)
	local item = items[itemId]
	if not item then
		return false, "UnknownItem"
	end
	if item.IsOwned then
		return false, "AlreadyOwned"
	end
	if not isUnlocked(item) then
		return false, "Locked"
	end
	if resolveOwner(item.Config.Duty) ~= player then
		return false, "NotYourDuty"
	end
	if not getEconomy().TrySpend(player, item.Config.Price) then
		return false, "NotEnoughCash"
	end

	item.IsOwned = true
	placeModel(item)
	refreshButtons()
	Module.Purchased:Fire(player, itemId, item.Spot.CFrame)
	return true, nil
end

local function onButtonTouched(item: Item, hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = if character then Players:GetPlayerFromCharacter(character) else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not player or not humanoid or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	local lastTouch = lastTouchAt[player]
	if lastTouch and now - lastTouch < BUTTON_TOUCH_COOLDOWN then
		return
	end
	lastTouchAt[player] = now

	Module:TryPurchase(player, item.Config.Id)
end

local function buttonText(config: ItemConfig): string
	local name = if config.Kind == "Upgrader"
		then `{config.DisplayName} x{config.Multiplier}`
		else config.DisplayName
	local price = if config.Price == 0 then "FREE" else NumberFormat.cash(config.Price)
	return `{name}\n{price}\n{config.Duty} duty`
end

local function makeButton(item: Item): BasePart
	local spot = item.ButtonSpot
	local button = Instance.new("Part")
	button.Name = `{item.Config.Id}Button`
	button.Anchored = true
	button.CanCollide = false
	button.Size = BUTTON_SIZE
	button.CFrame = spot.CFrame * CFrame.new(0, (BUTTON_SIZE.Y - spot.Size.Y) / 2, 0)
	button.Color = dutyColors[item.Config.Duty] or DEFAULT_DUTY_COLOR
	button.Material = Enum.Material.Neon
	button.Transparency = 0.3

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(220, 72)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	billboard.MaxDistance = 90
	billboard.LightInfluence = 0
	billboard.Parent = button

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = buttonText(item.Config)
	label.Parent = billboard

	button.Touched:Connect(function(hit)
		onButtonTouched(item, hit)
	end)
	button.Parent = getContainer()
	return button
end

-- Shows the buttons of items that are unlocked and not yet owned, and no others.
function refreshButtons()
	for _, itemId in itemOrder do
		local item = items[itemId]
		local shouldShow = not item.IsOwned and isUnlocked(item)
		if shouldShow and not item.Button then
			item.Button = makeButton(item)
		elseif not shouldShow and item.Button then
			item.Button:Destroy()
			item.Button = nil
		end
	end
end

--[[
	Adds an item to the tycoon: its config, where it stands, and where its
	buy button goes (its own spot when nil). Its button appears once the
	item it requires is owned.
]]
function Module:AddItem(config: ItemConfig, spot: BasePart, buttonSpot: BasePart?)
	assert(items[config.Id] == nil, "Each item id is added once")
	local item: Item = {
		Config = config,
		Spot = spot,
		ButtonSpot = buttonSpot or spot,
		IsOwned = false,
		Model = nil,
		Button = nil,
		Route = nil,
		NextDropAt = 0,
		FlowPosition = flowPosition(spot.Position),
	}
	items[config.Id] = item
	table.insert(itemOrder, config.Id)
	refreshButtons()
end

function Module:IsOwned(itemId: string): boolean
	local item = items[itemId]
	return item ~= nil and item.IsOwned
end

--[[
	Removes every bought item, so the tycoon starts over.
]]
function Module:Reset()
	generation += 1
	for _, item in items do
		if item.Model then
			item.Model:Destroy()
			item.Model = nil
		end
		item.IsOwned = false
		item.Route = nil
	end
	refreshButtons()
end

local function scheduleCredit(duty: string, value: number, delay: number)
	local scheduledGeneration = generation
	task.delay(delay, function()
		if generation ~= scheduledGeneration then
			return
		end
		local owner = resolveOwner(duty)
		if owner then
			getEconomy().Credit(owner, value)
		end
	end)
end

local function produce()
	local now = os.clock()
	local drops: { DropEvent } = {}
	for _, itemId in itemOrder do
		local item = items[itemId]
		local config = item.Config
		local route = item.Route
		if not item.IsOwned or config.Kind ~= "Dropper" or not route or now < item.NextDropAt then
			continue
		end
		item.NextDropAt = now + config.Interval

		-- A dropper whose duty nobody holds idles, so it doesn't pile up drops for the next holder.
		if not resolveOwner(config.Duty) then
			continue
		end
		table.insert(
			drops,
			{ Duty = config.Duty, Points = route.Points, Duration = route.Duration }
		)
		-- Rounded, since wallets hold whole dollars and would drop a small upgrade's fraction.
		local value = math.round(config.DropValue * getMultiplier(route.LandingPosition))
		scheduleCredit(config.Duty, value, route.Duration)
	end

	if #drops > 0 then
		TycoonNetwork.DropsSpawned:FireAllClients(drops)
	end
end

function Module:Init()
	Players.PlayerRemoving:Connect(function(player)
		lastTouchAt[player] = nil
	end)
end

function Module:Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed < UPDATE_INTERVAL then
			return
		end
		elapsed = 0
		produce()
	end)
end

return Module
