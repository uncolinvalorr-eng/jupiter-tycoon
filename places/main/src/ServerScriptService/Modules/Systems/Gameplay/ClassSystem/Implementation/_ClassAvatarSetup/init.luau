--!strict

const Players = game:GetService("Players")

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")

const ClassServerService = require("../SystemPackage/ClassServerService")
const ClassSharedService = require("../SystemPackage/ClassSharedService")

const SpaceArmor = require("@self/_SpaceArmor")

-- Dresses each character as its class's space soldier. Players never wear
-- their own avatar here: StarterPlayer.LoadCharacterAppearance is off in the
-- project, so everyone spawns as the same plain body and the class outfit
-- goes on top. A folder in Content/Avatars/<Class> holding Accessories,
-- clothing, and BodyColors replaces the placeholder armor.

const AVATAR_ATTRIBUTE = "AvatarClass"
-- How long to wait for a new character's body parts before giving up.
const BODY_TIMEOUT = 10

local Module = {}

local watched: { [Player]: true? } = {}

-- Removes anything worn: accessories, clothes, colors, the face, and old armor.
local function strip(character: Model)
	for _, child in character:GetChildren() do
		if
			child:IsA("Accessory")
			or child:IsA("Shirt")
			or child:IsA("Pants")
			or child:IsA("ShirtGraphic")
			or child:IsA("BodyColors")
			or child.Name == SpaceArmor.ArmorName
		then
			child:Destroy()
		end
	end
	local head = character:FindFirstChild("Head")
	local face = if head then head:FindFirstChildOfClass("Decal") else nil
	if face then
		face:Destroy()
	end
end

local function paintSuit(character: Model, color: Color3)
	local bodyColors = Instance.new("BodyColors")
	bodyColors.HeadColor3 = color
	bodyColors.TorsoColor3 = color
	bodyColors.LeftArmColor3 = color
	bodyColors.RightArmColor3 = color
	bodyColors.LeftLegColor3 = color
	bodyColors.RightLegColor3 = color
	bodyColors.Parent = character
end

local function dress(character: Model, className: string)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or character:GetAttribute(AVATAR_ATTRIBUTE) == className then
		return
	end
	character:SetAttribute(AVATAR_ATTRIBUTE, className)
	strip(character)

	local custom = ContentLibrary.find("Avatars", { className })
	if custom then
		for _, child in custom:GetChildren() do
			local copy = child:Clone()
			if copy:IsA("Accessory") then
				humanoid:AddAccessory(copy)
			else
				copy.Parent = character
			end
		end
		return
	end

	local suitColor = SpaceArmor.getSuitColor(className)
	if suitColor then
		paintSuit(character, suitColor)
	end
	SpaceArmor.dress(character, className)
end

local function dressPlayer(player: Player)
	local character = player.Character
	local className = ClassSharedService:GetClass(player)
	if character and className then
		dress(character, className)
	end
end

-- Armor is sized from the body, so it waits for the parts it covers to exist.
local function onCharacterAdded(player: Player, character: Model)
	local head = character:WaitForChild("Head", BODY_TIMEOUT)
	local humanoid = character:WaitForChild("Humanoid", BODY_TIMEOUT)
	if head and humanoid and player.Character == character then
		dressPlayer(player)
	end
end

local function onPlayerAdded(player: Player)
	if watched[player] then
		return
	end
	watched[player] = true
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	local character = player.Character
	if character then
		task.spawn(onCharacterAdded, player, character)
	end
end

function Module:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		watched[player] = nil
	end)
	ClassServerService.ClassChanged:Connect(dressPlayer)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return Module
