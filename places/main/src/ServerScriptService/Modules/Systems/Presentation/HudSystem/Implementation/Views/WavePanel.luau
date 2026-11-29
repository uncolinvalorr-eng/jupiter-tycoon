--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const Theme = require("./Theme")
const Widgets = require("./Widgets")

const PANEL_SIZE = UDim2.fromOffset(440, 112)
-- Narrow enough to sit between the status panel and the screen edge on a phone.
const COMPACT_PANEL_SIZE = UDim2.fromOffset(300, 100)

export type Props = {
	-- Touch layout: a narrower panel with smaller text.
	IsCompact: () -> boolean,
	Wave: () -> number,
	-- One of "Waiting", "Prep", "Wave", "Payout", "GameOver".
	Phase: () -> string,
	-- One of "None", "MiniBoss", "Boss".
	Boss: () -> string,
	EnemiesLeft: () -> number,
	HasWon: () -> boolean,
	-- Seconds until the phase ends, or nil when it has no timer.
	SecondsLeft: () -> number?,
	CoreHealth: () -> number,
	CoreMaxHealth: () -> number,
}

local Module = {}

local function formatSeconds(seconds: number?): string
	if not seconds then
		return ""
	end
	local whole = math.max(0, math.ceil(seconds))
	return string.format("  %d:%02d", whole // 60, whole % 60)
end

function Module.new(props: Props): Frame
	local function titleText(): string
		local boss = props.Boss()
		local suffix = if boss == "Boss"
			then "  ·  BOSS"
			elseif boss == "MiniBoss" then "  ·  MINI-BOSS"
			else ""
		return `WAVE {props.Wave()}{suffix}`
	end

	local function phaseText(): string
		local phase = props.Phase()
		if phase == "Prep" then
			return `Prepare{formatSeconds(props.SecondsLeft())}`
		elseif phase == "Wave" then
			return `Enemies left: {props.EnemiesLeft()}`
		elseif phase == "Payout" then
			return if props.HasWon() then "Final boss down! Endless mode" else "Wave cleared!"
		elseif phase == "GameOver" then
			return `Core destroyed! Restarting{formatSeconds(props.SecondsLeft())}`
		end
		return "Waiting for players"
	end

	local function coreRatio(): number
		local maximum = props.CoreMaxHealth()
		return if maximum > 0 then math.clamp(props.CoreHealth() / maximum, 0, 1) else 0
	end

	return Widgets.panel({
		Name = "WavePanel",
		Size = function()
			return if props.IsCompact() then COMPACT_PANEL_SIZE else PANEL_SIZE
		end,
		Position = UDim2.new(0.5, 0, 0, Theme.ScreenMargin),
		AnchorPoint = Vector2.new(0.5, 0),
		Children = {
			Widgets.label({
				Text = titleText,
				TextSize = function()
					return if props.IsCompact() then 22 else 30
				end,
				Size = UDim2.new(1, 0, 0, 32),
				Color = function()
					return if props.Boss() == "None" then Theme.Accent else Theme.Danger
				end,
				Font = Theme.TitleFont,
				Alignment = Enum.TextXAlignment.Center,
			}),
			Widgets.label({
				Text = phaseText,
				TextSize = function()
					return if props.IsCompact() then 16 else 20
				end,
				Size = UDim2.new(1, 0, 0, 24),
				Position = function()
					return UDim2.fromOffset(0, if props.IsCompact() then 28 else 36)
				end,
				Alignment = Enum.TextXAlignment.Center,
			}),
			create("Frame")({
				Name = "CoreBar",
				Size = UDim2.new(1, 0, 0, 22),
				Position = UDim2.fromScale(0, 1),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Theme.Track,

				create("UICorner")({
					CornerRadius = UDim.new(0, 6),
				}),
				create("Frame")({
					Name = "Fill",
					Size = function()
						return UDim2.fromScale(coreRatio(), 1)
					end,
					BackgroundColor3 = function()
						return Theme.Danger:Lerp(Theme.Accent, coreRatio())
					end,

					create("UICorner")({
						CornerRadius = UDim.new(0, 6),
					}),
				}),
				Widgets.label({
					Text = function()
						return `Core {math.ceil(props.CoreHealth())} / {props.CoreMaxHealth()}`
					end,
					TextSize = 16,
					Size = UDim2.fromScale(1, 1),
					Alignment = Enum.TextXAlignment.Center,
					ZIndex = 2,
				}),
			}),
		},
	})
end

return Module
