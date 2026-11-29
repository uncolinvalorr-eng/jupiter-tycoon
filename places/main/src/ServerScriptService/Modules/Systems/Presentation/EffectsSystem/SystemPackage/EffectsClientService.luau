--!strict

const TweenService = game:GetService("TweenService")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const EffectsNetwork = require("./EffectsNetwork")

const DEFAULT_LIFETIME = 2
const TRACER_FADE = TweenInfo.new(0.12, Enum.EasingStyle.Linear)
const TRACER_COLOR = Color3.fromRGB(255, 230, 150)
const TRACER_EFFECT_ID = "Tracer"

local Module = {}

-- Fires with the effect id and where it plays, whether or not the effect has a
-- template, so other systems (sounds) can follow along.
Module.Played = Signal.new() :: Signal.Signal<string, CFrame>

local findTemplate: (effectId: string) -> Instance? = function(_effectId)
	return nil
end
local container: Folder? = nil

local function getContainer(): Folder
	if container and container.Parent then
		return container
	end
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	container = folder
	return folder
end

local function makeInert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

local function emitAndPlay(root: Instance)
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			local count = descendant:GetAttribute("EmitCount")
			if typeof(count) == "number" then
				descendant:Emit(count)
			end
		elseif descendant:IsA("Sound") then
			descendant:Play()
		elseif descendant:IsA("BasePart") then
			makeInert(descendant)
		end
	end
end

--[[
	Sets where effects come from: a function that returns the template for an
	effect id, or nil when the game has none.
]]
function Module:SetTemplateFinder(finder: (effectId: string) -> Instance?)
	findTemplate = finder
end

--[[
	Plays an effect at the CFrame on this client only. Does nothing when the
	effect has no template.
]]
function Module:Play(effectId: string, cframe: CFrame)
	Module.Played:Fire(effectId, cframe)
	local template = findTemplate(effectId)
	if not template then
		return
	end

	local effect = template:Clone()
	local holder: Instance
	if effect:IsA("Attachment") then
		-- An Attachment needs a part to sit in.
		local part = Instance.new("Part")
		part.Name = effectId
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Transparency = 1
		part.CFrame = cframe
		makeInert(part)
		effect.Parent = part
		holder = part
	elseif effect:IsA("PVInstance") then
		effect:PivotTo(cframe)
		if effect:IsA("BasePart") then
			makeInert(effect)
		end
		holder = effect
	else
		effect:Destroy()
		warn(`Effect "{effectId}" must be a Part, Model, or Attachment`)
		return
	end

	holder.Parent = getContainer()
	emitAndPlay(holder)

	local lifetime = template:GetAttribute("Lifetime")
	task.delay(if typeof(lifetime) == "number" then lifetime else DEFAULT_LIFETIME, function()
		holder:Destroy()
	end)
end

--[[
	Draws a bullet's path from origin to target that fades out quickly. Uses
	the "Tracer" effect's part, stretched along its Z axis, or a thin glowing
	line when there is none.
]]
function Module:PlayTracer(origin: Vector3, target: Vector3)
	local length = (target - origin).Magnitude
	if length < 0.5 then
		return
	end

	local template = findTemplate(TRACER_EFFECT_ID)
	local part: BasePart
	if template and template:IsA("BasePart") then
		part = template:Clone()
		part.Size = Vector3.new(part.Size.X, part.Size.Y, length)
	else
		local line = Instance.new("Part")
		line.Size = Vector3.new(0.12, 0.12, length)
		line.Color = TRACER_COLOR
		line.Material = Enum.Material.Neon
		line.Transparency = 0.2
		part = line
	end

	makeInert(part)
	part.CastShadow = false
	part.CFrame = CFrame.lookAt((origin + target) / 2, target)
	part.Parent = getContainer()

	local fade = TweenService:Create(part, TRACER_FADE, { Transparency = 1 })
	fade.Completed:Once(function()
		part:Destroy()
	end)
	fade:Play()
end

function Module:Init()
	EffectsNetwork.Play.OnClientEvent:Connect(function(effectId: string, cframe: CFrame)
		Module:Play(effectId, cframe)
	end)
	EffectsNetwork.Tracer.OnClientEvent:Connect(function(origin: Vector3, target: Vector3)
		Module:PlayTracer(origin, target)
	end)
end

return Module
