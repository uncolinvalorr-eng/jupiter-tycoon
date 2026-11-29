--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const Theme = require("./Theme")

type Bindable<T> = T | () -> T

local Module = {}

--[[
	A rounded, padded panel. Children are applied inside it.
]]
function Module.panel(props: {
	Name: string,
	Size: Bindable<UDim2>,
	Position: Bindable<UDim2>,
	AnchorPoint: Bindable<Vector2>?,
	Children: { any },
}): Frame
	local padding = UDim.new(0, Theme.Padding)
	return create("Frame")({
		Name = props.Name,
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = Theme.PanelTransparency,

		create("UICorner")({
			CornerRadius = Theme.Corner,
		}),
		create("UIPadding")({
			PaddingTop = padding,
			PaddingBottom = padding,
			PaddingLeft = padding,
			PaddingRight = padding,
		}),

		props.Children,
	})
end

function Module.label(
	props: {
		Text: Bindable<string>,
		TextSize: Bindable<number>,
		Size: Bindable<UDim2>,
		Position: Bindable<UDim2>?,
		-- Wraps onto more lines instead of cutting the text off.
		IsWrapped: boolean?,
		Color: Bindable<Color3>?,
		Font: Enum.Font?,
		Alignment: Enum.TextXAlignment?,
		LayoutOrder: number?,
		ZIndex: number?,
	}
): TextLabel
	return create("TextLabel")({
		BackgroundTransparency = 1,
		Size = props.Size,
		Position = props.Position,
		Text = props.Text,
		TextSize = props.TextSize,
		TextColor3 = props.Color or Theme.Text,
		Font = props.Font or Theme.BodyFont,
		TextXAlignment = props.Alignment or Enum.TextXAlignment.Left,
		TextWrapped = props.IsWrapped == true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = props.LayoutOrder,
		ZIndex = props.ZIndex,
	})
end

return Module
