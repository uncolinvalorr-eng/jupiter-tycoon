--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create
const show = Vide.show

const Theme = require("./Theme")
const Widgets = require("./Widgets")

export type AbilityView = {
	Name: string,
	Color: Color3,
}

export type Props = {
	-- The player's ability, or nil before they have a class.
	Ability: () -> AbilityView?,
	-- Seconds until it's ready again; 0 when ready.
	SecondsLeft: () -> number,
	-- Touch hides the card: the touch button shows the ability and its countdown.
	IsTouchLayout: () -> boolean,
}

const SIZE = UDim2.fromOffset(240, 56)
-- Sits above the ammo panel, which is 80 tall at the bottom right.
const BOTTOM_OFFSET = Theme.ScreenMargin + 80 + 8

local Module = {}

local function card(ability: () -> AbilityView, secondsLeft: () -> number): Frame
	local function isReady(): boolean
		return secondsLeft() <= 0
	end

	return Widgets.panel({
		Name = "AbilityCard",
		Size = SIZE,
		Position = UDim2.new(1, -Theme.ScreenMargin, 1, -BOTTOM_OFFSET),
		AnchorPoint = Vector2.new(1, 1),
		Children = {
			create("UIStroke")({
				Color = function()
					return ability().Color
				end,
				Thickness = 2,
				Transparency = function()
					return if isReady() then 0 else 0.7
				end,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Widgets.label({
				Text = function()
					return `[E]  {ability().Name}`
				end,
				TextSize = 18,
				Size = UDim2.new(1, 0, 0, 20),
				Color = function()
					return if isReady() then ability().Color else Theme.MutedText
				end,
				Font = Theme.TitleFont,
			}),
			Widgets.label({
				Text = function()
					local seconds = secondsLeft()
					return if seconds > 0 then `Recharging  {math.ceil(seconds)}s` else "READY"
				end,
				TextSize = 14,
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 18),
				Color = function()
					return if isReady() then Theme.Text else Theme.MutedText
				end,
			}),
		},
	})
end

function Module.new(props: Props)
	local function visibleAbility(): AbilityView?
		return if props.IsTouchLayout() then nil else props.Ability()
	end
	return show(visibleAbility, function(ability: () -> AbilityView)
		return card(ability, props.SecondsLeft)
	end)
end

return Module
