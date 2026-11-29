--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const StatusPanel = require("./StatusPanel")
const Theme = require("./Theme")

export type Props = {
	-- Unspent skill points; the button lights up while there are any.
	Points: () -> number,
	-- Desktop shows the K shortcut and sits above the status panel; touch
	-- sits top left, clear of the thumbstick.
	IsTouchLayout: () -> boolean,
	OnActivated: () -> (),
}

const SIZE = UDim2.fromOffset(150, 44)
const GAP = 8

local Module = {}

function Module.new(props: Props): TextButton
	return create("TextButton")({
		Name = "SkillsButton",
		Size = SIZE,
		Position = function()
			if props.IsTouchLayout() then
				return UDim2.fromOffset(Theme.ScreenMargin, Theme.ScreenMargin)
			end
			local above = Theme.ScreenMargin + StatusPanel.DesktopSize.Y.Offset + GAP
			return UDim2.new(0, Theme.ScreenMargin, 1, -above)
		end,
		AnchorPoint = function()
			return if props.IsTouchLayout() then Vector2.zero else Vector2.new(0, 1)
		end,
		BackgroundColor3 = function()
			return if props.Points() > 0 then Theme.Accent else Theme.Panel
		end,
		BackgroundTransparency = function()
			return if props.Points() > 0 then 0 else Theme.PanelTransparency
		end,
		Text = function()
			local points = props.Points()
			local label = if points > 0 then `SKILLS ({points})` else "SKILLS"
			return if props.IsTouchLayout() then label else `{label}  [K]`
		end,
		TextSize = 18,
		TextColor3 = Theme.Text,
		Font = Theme.TitleFont,
		Activated = props.OnActivated,

		create("UICorner")({
			CornerRadius = Theme.Corner,
		}),
	})
end

return Module
