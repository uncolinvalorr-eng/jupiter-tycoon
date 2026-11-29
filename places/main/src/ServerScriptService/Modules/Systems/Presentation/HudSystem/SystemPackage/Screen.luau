--!strict

const GuiService = game:GetService("GuiService")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const batch = Vide.batch
const source = Vide.source

-- UI is authored in offsets for a screen this many pixels on its short side.
const REFERENCE_SHORT_SIDE = 1080
const MINIMUM_SCALE = 1
const MAXIMUM_SCALE = 3
const PHONE_SHORT_SIDE = 600
const FALLBACK_VIEWPORT = Vector2.new(1920, 1080)

local Module = {}

local viewport = source(FALLBACK_VIEWPORT)
local inset = source(Vector2.zero)
local prefersTouch = source(false)
local viewportConnection: RBXScriptConnection? = nil

local function refresh()
	local camera = workspace.CurrentCamera
	batch(function()
		-- ViewportSize can read (1, 1) before the first frame, which would pass for
		-- a tiny phone, so the fallback stays until a real size arrives.
		if camera and camera.ViewportSize.X > 1 and camera.ViewportSize.Y > 1 then
			viewport(camera.ViewportSize)
		end
		inset(GuiService:GetGuiInset())
		prefersTouch(UserInputService.PreferredInput == Enum.PreferredInput.Touch)
	end)
end

local function watchCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
	end
	local camera = workspace.CurrentCamera
	if camera then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
	refresh()
end

--[[
	How much the whole UI grows on this screen. Bind it to a UIScale under
	every ScreenGui the game builds. Screens smaller than the reference keep
	a scale of 1 and change layout instead.
]]
function Module.uiScale(): number
	local size = viewport()
	return math.clamp(math.min(size.X, size.Y) / REFERENCE_SHORT_SIDE, MINIMUM_SCALE, MAXIMUM_SCALE)
end

--[[
	The part of the screen below the Roblox topbar, in UI units.
]]
function Module.usableSize(): Vector2
	local scale = Module.uiScale()
	local size = viewport() / scale
	return Vector2.new(size.X, size.Y - inset().Y / scale)
end

--[[
	Whether the HUD should use its touch layout: touch controls are showing,
	or the screen is too small for the desktop layout.
]]
function Module.isTouchLayout(): boolean
	local size = Module.usableSize()
	return prefersTouch() or math.min(size.X, size.Y) < PHONE_SHORT_SIDE
end

if RunService:IsRunning() then
	watchCamera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
end

return Module
