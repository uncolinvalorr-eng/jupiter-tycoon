--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const show = Vide.show

const Theme = require("./Theme")
const Widgets = require("./Widgets")

export type WeaponView = {
	Name: string,
	Ammo: number,
	MagazineSize: number,
	IsReloading: boolean,
}

export type Props = {
	-- The equipped weapon, or nil when the player holds none.
	Weapon: () -> WeaponView?,
	-- Touch moves the panel up the right edge, clear of the jump button.
	IsTouchLayout: () -> boolean,
}

-- On touch, the panel sits just below the status panel in the top right.
const TOUCH_TOP = 160

local Module = {}

local function weaponPanel(weapon: () -> WeaponView, isTouchLayout: () -> boolean): Frame
	return Widgets.panel({
		Name = "AmmoPanel",
		Size = UDim2.fromOffset(240, 80),
		Position = function()
			return if isTouchLayout()
				then UDim2.new(1, -Theme.ScreenMargin, 0, TOUCH_TOP)
				else UDim2.new(1, -Theme.ScreenMargin, 1, -Theme.ScreenMargin)
		end,
		AnchorPoint = function()
			return if isTouchLayout() then Vector2.new(1, 0) else Vector2.new(1, 1)
		end,
		Children = {
			Widgets.label({
				Text = function()
					return weapon().Name
				end,
				TextSize = 18,
				Size = UDim2.new(1, 0, 0, 22),
				Color = Theme.MutedText,
				Alignment = Enum.TextXAlignment.Right,
			}),
			Widgets.label({
				Text = function()
					local current = weapon()
					return if current.IsReloading
						then "Reloading"
						else `{current.Ammo} / {current.MagazineSize}`
				end,
				TextSize = 30,
				Size = UDim2.new(1, 0, 0, 32),
				Position = UDim2.fromOffset(0, 24),
				Color = function()
					local current = weapon()
					return if current.IsReloading or current.Ammo == 0
						then Theme.Danger
						else Theme.Text
				end,
				Font = Theme.TitleFont,
				Alignment = Enum.TextXAlignment.Right,
			}),
		},
	})
end

function Module.new(props: Props)
	return show(props.Weapon, function(weapon)
		return weaponPanel(weapon, props.IsTouchLayout)
	end)
end

return Module
