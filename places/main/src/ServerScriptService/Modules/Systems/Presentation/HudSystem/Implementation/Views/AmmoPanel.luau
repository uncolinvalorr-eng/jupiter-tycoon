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

-- On touch, the panel sits just below the status panel in the top right,
-- short enough to end above the jump button on a phone.
const TOUCH_TOP = 184
const DESKTOP_SIZE = UDim2.fromOffset(240, 80)
const TOUCH_SIZE = UDim2.fromOffset(220, 58)

local Module = {}

local function weaponPanel(weapon: () -> WeaponView, isTouchLayout: () -> boolean): Frame
	return Widgets.panel({
		Name = "AmmoPanel",
		Size = function()
			return if isTouchLayout() then TOUCH_SIZE else DESKTOP_SIZE
		end,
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
				TextSize = function()
					return if isTouchLayout() then 14 else 18
				end,
				Size = function()
					return UDim2.new(1, 0, 0, if isTouchLayout() then 14 else 22)
				end,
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
				TextSize = function()
					return if isTouchLayout() then 22 else 30
				end,
				Size = function()
					return UDim2.new(1, 0, 0, if isTouchLayout() then 20 else 32)
				end,
				Position = function()
					return UDim2.fromOffset(0, if isTouchLayout() then 14 else 24)
				end,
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
