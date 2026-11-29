--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const Theme = require("./Theme")
const Widgets = require("./Widgets")

const CARD_SIZE = UDim2.fromOffset(185, 300)
const BUTTON_HEIGHT = 56

export type ClassOption = {
	Id: string,
	DisplayName: string,
	Description: string,
	Color: Color3,
	MaxHealth: number,
	WalkSpeed: number,
}

export type Props = {
	Classes: { ClassOption },
	-- The display name of the player holding each taken class, keyed by class id.
	Owners: () -> { [string]: string },
	-- Shrinks the panel to fit small screens; 1 is full size.
	Scale: () -> number,
	OnPick: (classId: string) -> (),
}

local Module = {}

-- The panel's full size, so a caller can work out how far it must shrink to fit.
Module.Size = Vector2.new(820, 400)

local function classCard(option: ClassOption, order: number, props: Props): Frame
	local function owner(): string?
		return props.Owners()[option.Id]
	end

	return create("Frame")({
		Name = option.Id,
		Size = CARD_SIZE,
		LayoutOrder = order,
		BackgroundColor3 = Theme.Track,

		create("UICorner")({
			CornerRadius = Theme.Corner,
		}),
		create("UIPadding")({
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}),

		Widgets.label({
			Text = option.DisplayName,
			TextSize = 24,
			Size = UDim2.new(1, 0, 0, 28),
			Color = option.Color,
			Font = Theme.TitleFont,
		}),
		create("TextLabel")({
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 110),
			Text = option.Description,
			TextSize = 17,
			TextColor3 = Theme.Text,
			Font = Theme.BodyFont,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}),
		Widgets.label({
			Text = `Health {option.MaxHealth}  ·  Speed {option.WalkSpeed}`,
			TextSize = 16,
			Size = UDim2.new(1, 0, 0, 20),
			Position = UDim2.new(0, 0, 1, -BUTTON_HEIGHT - 28),
			Color = Theme.MutedText,
		}),
		create("TextButton")({
			Name = "Pick",
			Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT),
			Position = UDim2.fromScale(0, 1),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = function()
				return if owner() then Theme.Disabled else option.Color
			end,
			Text = function()
				local takenBy = owner()
				return if takenBy then `Taken by {takenBy}` else "Pick"
			end,
			TextSize = 20,
			TextColor3 = Theme.Text,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Font = Theme.TitleFont,
			Activated = function()
				if not owner() then
					props.OnPick(option.Id)
				end
			end,

			create("UICorner")({
				CornerRadius = UDim.new(0, 10),
			}),
		}),
	})
end

function Module.new(props: Props): Frame
	local cards = {}
	for order, option in props.Classes do
		table.insert(cards, classCard(option, order, props))
	end

	return Widgets.panel({
		Name = "ClassPicker",
		Size = UDim2.fromOffset(Module.Size.X, Module.Size.Y),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Children = {
			create("UIScale")({
				Scale = props.Scale,
			}),
			Widgets.label({
				Text = "Choose your class",
				TextSize = 30,
				Size = UDim2.new(1, 0, 0, 36),
				Font = Theme.TitleFont,
				Alignment = Enum.TextXAlignment.Center,
			}),
			create("Frame")({
				Name = "Cards",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 52),
				Size = UDim2.new(1, 0, 1, -52),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 12),
				}),
				cards,
			}),
		},
	})
end

return Module
