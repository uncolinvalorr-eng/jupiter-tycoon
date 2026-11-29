--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const AmmoPanel = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/AmmoPanel"
)

type StoryProps = {
	controls: {
		-- Off shows nothing, as when the player holds no weapon.
		HasWeapon: () -> boolean,
		Name: () -> string,
		Ammo: () -> number,
		MagazineSize: () -> number,
		IsReloading: () -> boolean,
		IsTouchLayout: () -> boolean,
	},
}

local function story(props: StoryProps)
	local controls = props.controls
	return AmmoPanel.new({
		Weapon = function()
			if not controls.HasWeapon() then
				return nil
			end
			return {
				Name = controls.Name(),
				Ammo = controls.Ammo(),
				MagazineSize = controls.MagazineSize(),
				IsReloading = controls.IsReloading(),
			}
		end,
		IsTouchLayout = controls.IsTouchLayout,
	})
end

return {
	summary = "The equipped weapon's ammo, bottom right on desktop and up the right edge on touch.",
	vide = Vide,
	controls = {
		HasWeapon = true,
		Name = "Storm Rifle",
		Ammo = 24,
		MagazineSize = 30,
		IsReloading = false,
		IsTouchLayout = false,
	},
	story = story,
}
