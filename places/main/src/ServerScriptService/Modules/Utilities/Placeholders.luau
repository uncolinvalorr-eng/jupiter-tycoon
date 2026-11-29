--!strict

-- Grey-box stand-ins for art that is not in ReplicatedStorage.Content yet.

local Module = {}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
}): Part
	local part = Instance.new("Part")
	part.Name = props.Name
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Shape = props.Shape or Enum.PartType.Block
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function weld(part0: BasePart, part1: BasePart)
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = part0
	constraint.Part1 = part1
	constraint.Parent = part0
end

--[[
	A walking enemy: a HumanoidRootPart, a body, and a head, with a Humanoid.
	Its pivot is at its feet.
]]
function Module.enemy(scale: number, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Enemy"

	local hipHeight = 2 * scale
	local root = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1) * scale,
		CFrame = CFrame.new(0, hipHeight + scale, 0),
		Color = color,
	})
	root.Transparency = 1
	root.Parent = model

	local body = makePart({
		Name = "Torso",
		Size = Vector3.new(2, 3, 1.4) * scale,
		CFrame = root.CFrame,
		Color = color,
	})
	body.Massless = true
	body.CanCollide = false
	body.Parent = model
	weld(root, body)

	local head = makePart({
		Name = "Head",
		Size = Vector3.new(1.4, 1.4, 1.4) * scale,
		CFrame = root.CFrame * CFrame.new(0, 2.2 * scale, 0),
		Color = color:Lerp(Color3.new(1, 1, 1), 0.3),
		Material = Enum.Material.Neon,
	})
	head.Massless = true
	head.CanCollide = false
	head.Parent = model
	weld(root, head)

	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = hipHeight
	humanoid.RequiresNeck = false
	humanoid.Parent = model

	model.PrimaryPart = root
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

--[[
	A gun Tool with a single Handle.
]]
function Module.weapon(color: Color3): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Weapon"
	tool.CanBeDropped = false

	local handle = makePart({
		Name = "Handle",
		Size = Vector3.new(0.4, 0.8, 2.4),
		CFrame = CFrame.identity,
		Color = color,
		Material = Enum.Material.Metal,
	})
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	tool.GripPos = Vector3.new(0, -0.2, 0.4)
	return tool
end

--[[
	A dropper machine with its pivot at the bottom center and a DropPoint
	attachment where its drops appear.
]]
function Module.dropper(color: Color3, tier: number): Model
	local model = Instance.new("Model")
	model.Name = "Dropper"

	local height = 4 + tier
	local base = makePart({
		Name = "Base",
		Size = Vector3.new(4, height, 4),
		CFrame = CFrame.new(0, height / 2, 0),
		Color = Color3.fromRGB(70, 70, 80),
		Material = Enum.Material.Metal,
	})
	base.Anchored = true
	base.Parent = model

	local top = makePart({
		Name = "Top",
		Size = Vector3.new(3, 1, 3),
		CFrame = CFrame.new(0, height + 0.5, 0),
		Color = color,
		Material = Enum.Material.Neon,
	})
	top.Anchored = true
	top.Parent = model

	local dropPoint = Instance.new("Attachment")
	dropPoint.Name = "DropPoint"
	dropPoint.Position = Vector3.new(0, height / 2 + 1.5, 0)
	dropPoint.Parent = base

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

--[[
	An arch that drops ride through, spanning width studs along its X axis,
	with its pivot at the bottom center.
]]
function Module.upgrader(color: Color3, width: number): Model
	local model = Instance.new("Model")
	model.Name = "Upgrader"

	local postHeight = 5
	local frameColor = Color3.fromRGB(70, 70, 80)
	for _, side in { -1, 1 } do
		local post = makePart({
			Name = "Post",
			Size = Vector3.new(1, postHeight, 1.5),
			CFrame = CFrame.new(side * (width / 2 + 0.5), postHeight / 2, 0),
			Color = frameColor,
			Material = Enum.Material.Metal,
		})
		post.Anchored = true
		post.Parent = model
	end

	local beam = makePart({
		Name = "Beam",
		Size = Vector3.new(width + 2, 1, 1.5),
		CFrame = CFrame.new(0, postHeight + 0.5, 0),
		Color = frameColor,
		Material = Enum.Material.Metal,
	})
	beam.Anchored = true
	beam.Parent = model

	local field = makePart({
		Name = "Field",
		Size = Vector3.new(width, postHeight, 0.2),
		CFrame = CFrame.new(0, postHeight / 2, 0),
		Color = color,
		Material = Enum.Material.Neon,
	})
	field.Anchored = true
	field.Transparency = 0.6
	field.CanCollide = false
	field.CanQuery = false
	field.Parent = model

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

--[[
	A sentry turret with its pivot at the bottom center, facing -Z, and a
	Muzzle attachment at the end of its barrel.
]]
function Module.turret(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "SentryTurret"
	local metal = Color3.fromRGB(58, 58, 66)

	local base = makePart({
		Name = "Base",
		Size = Vector3.new(2.4, 3, 3),
		CFrame = CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = metal,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Cylinder,
	})
	base.Parent = model

	local head = makePart({
		Name = "Head",
		Size = Vector3.new(2, 1.3, 2.2),
		CFrame = CFrame.new(0, 3, 0),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
	})
	head.Parent = model

	local barrel = makePart({
		Name = "Barrel",
		Size = Vector3.new(0.35, 0.35, 2.2),
		CFrame = CFrame.new(0, 3, -1.9),
		Color = metal,
		Material = Enum.Material.Metal,
	})
	barrel.Parent = model

	local lens = makePart({
		Name = "Eye",
		Size = Vector3.new(0.6, 0.3, 0.1),
		CFrame = CFrame.new(0, 3.3, -1.12),
		Color = Color3.fromRGB(110, 230, 255),
		Material = Enum.Material.Neon,
	})
	lens.Parent = model

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -1.1)
	muzzle.Parent = barrel

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

--[[
	The small block that rides a conveyor.
]]
function Module.drop(color: Color3): Part
	local part = makePart({
		Name = "Drop",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.identity,
		Color = color,
		Material = Enum.Material.Neon,
	})
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

return Module
