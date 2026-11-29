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
	Level: () -> number,
	Xp: () -> number,
	-- XP needed for the next level, or 0 at the max level.
	XpToNext: () -> number,
	-- Touch puts a narrower panel top right, since the thumbstick takes the
	-- bottom left and the wave panel the top center.
	IsTouchLayout: () -> boolean,
}

const XP_ROW_HEIGHT = 20

-- The panel's height in each layout, so other panels can stack beside it.
local Module = {}
Module.DesktopSize = UDim2.fromOffset(340, 162)
Module.TouchSize = UDim2.fromOffset(250, 158)

local function xpRow(props: Props): Frame
	local function ratio(): number
		local needed = props.XpToNext()
		return if needed > 0 then math.clamp(props.Xp() / needed, 0, 1) else 1
	end

	return create("Frame")({
		Name = "XpRow",
		Size = UDim2.new(1, 0, 0, XP_ROW_HEIGHT),
		BackgroundTransparency = 1,
		LayoutOrder = 4,

		Widgets.label({
			Text = function()
				return `LV {props.Level()}`
			end,
			TextSize = 16,
			Size = UDim2.new(0, 52, 1, 0),
			Color = Theme.Accent,
			Font = Theme.TitleFont,
		}),
		create("Frame")({
			Name = "Bar",
			Position = UDim2.fromOffset(56, 4),
			Size = UDim2.new(1, -56, 1, -8),
			BackgroundColor3 = Theme.Track,

			create("UICorner")({
				CornerRadius = UDim.new(0, 4),
			}),
			create("Frame")({
				Name = "Fill",
				Size = function()
					return UDim2.fromScale(ratio(), 1)
				end,
				BackgroundColor3 = Theme.Accent,

				create("UICorner")({
					CornerRadius = UDim.new(0, 4),
				}),
			}),
			Widgets.label({
				Text = function()
					local needed = props.XpToNext()
					return if needed > 0 then `{props.Xp()} / {needed} XP` else "MAX LEVEL"
				end,
				TextSize = 11,
				Size = UDim2.fromScale(1, 1),
				Alignment = Enum.TextXAlignment.Center,
				ZIndex = 2,
			}),
		}),
	})
end

function Module.new(props: Props): Frame
	return Widgets.panel({
		Name = "StatusPanel",
		Size = function()
			return if props.IsTouchLayout() then Module.TouchSize else Module.DesktopSize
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
			xpRow(props),
		},
	})
end

return Module
