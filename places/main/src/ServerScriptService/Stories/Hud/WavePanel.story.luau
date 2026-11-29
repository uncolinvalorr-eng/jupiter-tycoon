--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const WavePanel = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/WavePanel"
)

type StoryProps = {
	controls: {
		Wave: () -> number,
		-- Waiting, Prep, Wave, Payout, or GameOver.
		Phase: () -> string,
		-- None, MiniBoss, or Boss.
		Boss: () -> string,
		EnemiesLeft: () -> number,
		HasWon: () -> boolean,
		-- Below 0 means the phase has no timer.
		SecondsLeft: () -> number,
		CoreHealth: () -> number,
		CoreMaxHealth: () -> number,
		-- The touch layout's narrower panel.
		IsCompact: () -> boolean,
	},
}

local function story(props: StoryProps)
	local controls = props.controls
	return WavePanel.new({
		IsCompact = controls.IsCompact,
		Wave = controls.Wave,
		Phase = controls.Phase,
		Boss = controls.Boss,
		EnemiesLeft = controls.EnemiesLeft,
		HasWon = controls.HasWon,
		SecondsLeft = function()
			local seconds = controls.SecondsLeft()
			return if seconds >= 0 then seconds else nil
		end,
		CoreHealth = controls.CoreHealth,
		CoreMaxHealth = controls.CoreMaxHealth,
	})
end

return {
	summary = "The wave, phase, countdown, and core health bar at the top of the screen.",
	vide = Vide,
	controls = {
		Wave = 10,
		Phase = "Prep",
		Boss = "Boss",
		EnemiesLeft = 24,
		HasWon = false,
		SecondsLeft = 17,
		CoreHealth = 640,
		CoreMaxHealth = 1000,
		IsCompact = false,
	},
	story = story,
}
