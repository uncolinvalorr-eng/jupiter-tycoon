--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const AbilityCard = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/AbilityCard"
)

type StoryProps = {
	controls: {
		Name: () -> string,
		Color: () -> Color3,
		-- 0 shows the ready state.
		SecondsLeft: () -> number,
		-- On, the card hides: touch players use the touch button instead.
		IsTouchLayout: () -> boolean,
	},
}

local function story(props: StoryProps)
	local controls = props.controls
	return AbilityCard.new({
		Ability = function()
			return { Name = controls.Name(), Color = controls.Color() }
		end,
		SecondsLeft = controls.SecondsLeft,
		IsTouchLayout = controls.IsTouchLayout,
	})
end

return {
	summary = "The class ability's name, key, and countdown, bottom right on desktop.",
	vide = Vide,
	controls = {
		Name = "Shockwave",
		Color = Color3.fromRGB(230, 90, 70),
		SecondsLeft = 0,
		IsTouchLayout = false,
	},
	story = story,
}
