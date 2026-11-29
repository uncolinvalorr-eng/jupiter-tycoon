--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")

const Theme = require("./Theme")
const Widgets = require("./Widgets")

export type ClassView = {
	Name: string,
	Color: Color3,
}

export type Props = {
	Cash: () -> number,
	-- The player's class, or nil before they pick one.
	Class: () -> ClassView?,
	Duties: () -> { string },
	-- Touch puts a narrower panel top right, since the thumbstick takes the
	-- bottom left and the wave panel the top center.
	IsTouchLayout: () -> boolean,
}

const DESKTOP_SIZE = UDim2.fromOffset(340, 136)
const TOUCH_SIZE = UDim2.fromOffset(250, 132)

local Module = {}

function Module.new(props: Props): Frame
	return Widgets.panel({
		Name = "StatusPanel",
		Size = function()
			return if props.IsTouchLayout() then TOUCH_SIZE else DESKTOP_SIZE
		end,
		Position = function()
			return if props.IsTouchLayout()
				then UDim2.new(1, -Theme.ScreenMargin, 0, Theme.ScreenMargin)
				else UDim2.new(0, Theme.ScreenMargin, 1, -Theme.ScreenMargin)
		end,
		AnchorPoint = function()
			return if props.IsTouchLayout() then Vector2.new(1, 0) else Vector2.new(0, 1)
		end,
		Children = {
			create("UIListLayout")({
				Padding = UDim.new(0, 2),
			}),
			Widgets.label({
				Text = function()
					return NumberFormat.cash(props.Cash())
				end,
				TextSize = 34,
				Size = UDim2.new(1, 0, 0, 38),
				Color = Theme.Cash,
				Font = Theme.TitleFont,
				LayoutOrder = 1,
			}),
			Widgets.label({
				Text = function()
					local class = props.Class()
					return if class then class.Name else "No class yet"
				end,
				TextSize = 22,
				Size = UDim2.new(1, 0, 0, 26),
				Color = function()
					local class = props.Class()
					return if class then class.Color else Theme.MutedText
				end,
				Font = Theme.TitleFont,
				LayoutOrder = 2,
			}),
			Widgets.label({
				Text = function()
					local duties = props.Duties()
					return if #duties > 0
						then `Duties: {table.concat(duties, ", ")}`
						else "Duties: pick a class first"
				end,
				TextSize = function()
					return if props.IsTouchLayout() then 16 else 18
				end,
				Size = UDim2.new(1, 0, 0, 44),
				Color = Theme.MutedText,
				IsWrapped = true,
				LayoutOrder = 3,
			}),
		},
	})
end

return Module
