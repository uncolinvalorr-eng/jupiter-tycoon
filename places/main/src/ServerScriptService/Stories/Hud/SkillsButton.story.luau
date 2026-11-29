--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const SkillsButton = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/SkillsButton"
)

type StoryProps = {
	controls: {
		-- Above 0, the button lights up and shows the count.
		Points: () -> number,
		IsTouchLayout: () -> boolean,
	},
}

local function story(props: StoryProps)
	return SkillsButton.new({
		Points = props.controls.Points,
		IsTouchLayout = props.controls.IsTouchLayout,
		OnActivated = function()
			print("Toggle the skill tree")
		end,
	})
end

return {
	summary = "Opens the skill tree; lights up while there are points to spend.",
	vide = Vide,
	controls = {
		Points = 2,
		IsTouchLayout = false,
	},
	story = story,
}
