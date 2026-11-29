--!strict

-- Grey-box space-soldier armor for each class. Each piece is sized from the
-- body part it covers and welded on, so it fits any avatar: R6 or R15, classic
-- or dynamic head. Replace it per class with your own in
-- places/main/content/Avatars/<Class>.

export type Look = {
	Suit: Color3,
	Armor: Color3,
	Visor: Color3,
	-- How big the shoulder pads are; 1 is standard.
	ShoulderScale: number,
}

-- The Model holding a character's armor, so a redress can find and replace it.
const ARMOR_NAME = "SpaceArmor"

local Module = {}

Module.ArmorName = ARMOR_NAME

Module.Looks = {
	Vanguard = {
		Suit = Color3.fromRGB(38, 38, 44),
		Armor = Color3.fromRGB(170, 52, 46),
		Visor = Color3.fromRGB(255, 150, 60),
		ShoulderScale = 1.35,
	},
	Medic = {
		Suit = Color3.fromRGB(58, 68, 64),
		Armor = Color3.fromRGB(232, 234, 236),
		Visor = Color3.fromRGB(90, 220, 130),
		ShoulderScale = 0.9,
	},
	Miner = {
		Suit = Color3.fromRGB(72, 56, 40),
		Armor = Color3.fromRGB(226, 168, 52),
		Visor = Color3.fromRGB(255, 200, 90),
		ShoulderScale = 1,
	},
	Engineer = {
		Suit = Color3.fromRGB(44, 50, 62),
		Armor = Color3.fromRGB(62, 122, 204),
		Visor = Color3.fromRGB(110, 230, 255),
		ShoulderScale = 1,
	},
} :: { [string]: Look }

-- A piece of armor welded to a body part, `offset` from the part's center in its space.
local function weldPiece(
	armor: Model,
	base: BasePart,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local piece = Instance.new("Part")
	piece.Name = "Armor"
	piece.Size = size
	piece.CFrame = base.CFrame * offset
	piece.Color = color
	piece.Material = material
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = armor
	return piece
end

local function findPart(character: Model, names: { string }): BasePart?
	for _, name in names do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

local function fitHelmet(armor: Model, head: BasePart, className: string, look: Look)
	local size = head.Size
	local shell = Vector3.new(size.X * 1.12, size.Y * 1.04, size.Z * 1.1)
	weldPiece(armor, head, shell, CFrame.identity, look.Armor, Enum.Material.SmoothPlastic)

	-- The visor sits on the helmet's front face, a little above center.
	local front = -shell.Z / 2 - 0.04
	local visorY = size.Y * 0.08
	weldPiece(
		armor,
		head,
		Vector3.new(shell.X * 0.82, size.Y * 0.3, 0.12),
		CFrame.new(0, visorY, front),
		look.Visor,
		Enum.Material.Neon
	)

	local top = shell.Y / 2
	if className == "Miner" then
		local lamp = weldPiece(
			armor,
			head,
			Vector3.new(0.35, 0.3, 0.25),
			CFrame.new(0, top * 0.75, front - 0.05),
			look.Visor,
			Enum.Material.Neon
		)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Range = 30
		light.Angle = 50
		light.Brightness = 2
		light.Color = look.Visor
		light.Parent = lamp
	elseif className == "Engineer" then
		weldPiece(
			armor,
			head,
			Vector3.new(0.1, 1.1, 0.1),
			CFrame.new(shell.X * 0.35, top + 0.5, 0.2),
			look.Suit,
			Enum.Material.Metal
		)
		weldPiece(
			armor,
			head,
			Vector3.new(0.22, 0.22, 0.22),
			CFrame.new(shell.X * 0.35, top + 1.1, 0.2),
			look.Visor,
			Enum.Material.Neon
		)
	elseif className == "Vanguard" then
		weldPiece(
			armor,
			head,
			Vector3.new(0.3, 0.35, shell.Z * 0.85),
			CFrame.new(0, top + 0.12, 0),
			look.Armor,
			Enum.Material.SmoothPlastic
		)
	elseif className == "Medic" then
		local crossY = visorY + size.Y * 0.25
		weldPiece(
			armor,
			head,
			Vector3.new(0.5, 0.15, 0.1),
			CFrame.new(0, crossY, front),
			look.Visor,
			Enum.Material.Neon
		)
		weldPiece(
			armor,
			head,
			Vector3.new(0.15, 0.5, 0.1),
			CFrame.new(0, crossY, front),
			look.Visor,
			Enum.Material.Neon
		)
	end
end

local function fitTorso(armor: Model, torso: BasePart, className: string, look: Look)
	local size = torso.Size
	local front = -size.Z / 2 - 0.12
	local back = size.Z / 2

	weldPiece(
		armor,
		torso,
		Vector3.new(size.X * 1.06, size.Y * 0.8, 0.3),
		CFrame.new(0, size.Y * 0.06, front),
		look.Armor,
		Enum.Material.SmoothPlastic
	)
	weldPiece(
		armor,
		torso,
		Vector3.new(0.6, 0.25, 0.1),
		CFrame.new(0, size.Y * 0.2, front - 0.18),
		look.Visor,
		Enum.Material.Neon
	)

	local packDepth = 0.8
	local packZ = back + packDepth / 2
	weldPiece(
		armor,
		torso,
		Vector3.new(size.X * 0.7, size.Y * 0.9, packDepth),
		CFrame.new(0, 0, packZ),
		look.Suit,
		Enum.Material.Metal
	)
	local packBack = packZ + packDepth / 2
	if className == "Medic" then
		-- A cross on the medical pack.
		weldPiece(
			armor,
			torso,
			Vector3.new(0.7, 0.22, 0.1),
			CFrame.new(0, 0.1, packBack + 0.05),
			look.Visor,
			Enum.Material.Neon
		)
		weldPiece(
			armor,
			torso,
			Vector3.new(0.22, 0.7, 0.1),
			CFrame.new(0, 0.1, packBack + 0.05),
			look.Visor,
			Enum.Material.Neon
		)
	else
		-- Twin thruster tanks.
		for _, side in { -1, 1 } do
			local x = side * size.X * 0.22
			weldPiece(
				armor,
				torso,
				Vector3.new(0.5, size.Y * 0.8, 0.5),
				CFrame.new(x, 0, packBack + 0.15),
				look.Armor,
				Enum.Material.SmoothPlastic
			)
			weldPiece(
				armor,
				torso,
				Vector3.new(0.35, 0.15, 0.35),
				CFrame.new(x, -size.Y * 0.42, packBack + 0.15),
				look.Visor,
				Enum.Material.Neon
			)
		end
	end
end

local function fitShoulder(armor: Model, arm: BasePart, look: Look)
	local size = arm.Size
	local scale = look.ShoulderScale
	local padSize = Vector3.new(size.X * 1.3, 0.5, size.Z * 1.3) * scale
	local padY = size.Y / 2 + 0.05
	weldPiece(armor, arm, padSize, CFrame.new(0, padY, 0), look.Armor, Enum.Material.SmoothPlastic)
	weldPiece(
		armor,
		arm,
		Vector3.new(padSize.X * 1.02, 0.12, 0.3 * scale),
		CFrame.new(0, padY + 0.1, -padSize.Z / 2 + 0.15),
		look.Visor,
		Enum.Material.Neon
	)
end

--[[
	Puts the class's armor on the character, replacing any it already wears.
	Returns false for a class without a look.
]]
function Module.dress(character: Model, className: string): boolean
	local look = Module.Looks[className]
	if not look then
		return false
	end

	local old = character:FindFirstChild(ARMOR_NAME)
	if old then
		old:Destroy()
	end
	local armor = Instance.new("Model")
	armor.Name = ARMOR_NAME

	local head = findPart(character, { "Head" })
	local torso = findPart(character, { "UpperTorso", "Torso" })
	local leftArm = findPart(character, { "LeftUpperArm", "Left Arm" })
	local rightArm = findPart(character, { "RightUpperArm", "Right Arm" })
	if head then
		fitHelmet(armor, head, className, look)
	end
	if torso then
		fitTorso(armor, torso, className, look)
	end
	for _, arm in { leftArm, rightArm } do
		if arm then
			fitShoulder(armor, arm, look)
		end
	end

	armor.Parent = character
	return true
end

function Module.getSuitColor(className: string): Color3?
	local look = Module.Looks[className]
	return if look then look.Suit else nil
end

return Module
