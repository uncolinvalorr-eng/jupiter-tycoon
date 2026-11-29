--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const create = Vide.create

const Theme = require("./Theme")
const Widgets = require("./Widgets")

export type SkillView = {
	Id: string,
	DisplayName: string,
	-- What each rank does, such as "+5% weapon damage per rank".
	Description: string,
	MaxRank: number,
}

export type SubclassView = {
	DisplayName: string,
	Description: string,
	RequiredLevel: number,
}

export type BranchView = {
	DisplayName: string,
	Skills: { SkillView },
	Subclass: SubclassView,
}

-- Why a skill can't take a point: "Maxed", "Locked" (the skill above it has
-- no rank yet), or "NoPoints". Nil when it can.
export type Refusal = "Maxed" | "Locked" | "NoPoints"

export type Props = {
	ClassName: string,
	ClassColor: Color3,
	Branches: { BranchView },
	-- Ranks spent in each skill, keyed by skill id.
	Ranks: () -> { [string]: number },
	Points: () -> number,
	GetRefusal: (skillId: string) -> Refusal?,
	-- Shrinks the panel to fit small screens; 1 is full size.
	Scale: () -> number,
	OnSpend: (skillId: string) -> (),
	OnClose: () -> (),
}

const COLUMN_WIDTH = 280
const SKILL_HEIGHT = 66
const SUBCLASS_HEIGHT = 74
const HEADER_HEIGHT = 44
const GAP = 10

local Module = {}

-- The panel's full size, so a caller can work out how far it must shrink to fit.
Module.Size = Vector2.new(COLUMN_WIDTH * 3 + GAP * 2 + 24, 480)

local function skillRow(
	skill: SkillView,
	previous: SkillView?,
	order: number,
	props: Props
): TextButton
	local function rank(): number
		return props.Ranks()[skill.Id] or 0
	end
	local function refusal(): Refusal?
		return props.GetRefusal(skill.Id)
	end
	local function statusText(): string
		local reason = refusal()
		if reason == "Maxed" then
			return "Maxed"
		elseif reason == "Locked" then
			return if previous then `Needs {previous.DisplayName}` else "Locked"
		elseif reason == "NoPoints" then
			return "No skill points"
		end
		return "Click to learn"
	end

	return create("TextButton")({
		Name = skill.Id,
		Size = UDim2.new(1, 0, 0, SKILL_HEIGHT),
		LayoutOrder = order,
		Text = "",
		BackgroundColor3 = function()
			local reason = refusal()
			if reason == nil then
				return props.ClassColor
			end
			return if reason == "Maxed"
				then Theme.Track:Lerp(props.ClassColor, 0.35)
				else Theme.Track
		end,
		Activated = function()
			if refusal() == nil then
				props.OnSpend(skill.Id)
			end
		end,

		create("UICorner")({
			CornerRadius = UDim.new(0, 10),
		}),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 6),
		}),
		Widgets.label({
			Text = skill.DisplayName,
			TextSize = 18,
			Size = UDim2.new(1, -50, 0, 20),
			Font = Theme.TitleFont,
		}),
		Widgets.label({
			Text = function()
				return `{rank()}/{skill.MaxRank}`
			end,
			TextSize = 18,
			Size = UDim2.fromOffset(50, 20),
			Position = UDim2.new(1, -50, 0, 0),
			Font = Theme.TitleFont,
			Alignment = Enum.TextXAlignment.Right,
		}),
		Widgets.label({
			Text = skill.Description,
			TextSize = 14,
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, 22),
			Color = Theme.Text,
		}),
		Widgets.label({
			Text = statusText,
			TextSize = 13,
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, 40),
			Color = Theme.MutedText,
		}),
	})
end

local function subclassCard(subclass: SubclassView, order: number): Frame
	return create("Frame")({
		Name = "Subclass",
		Size = UDim2.new(1, 0, 0, SUBCLASS_HEIGHT),
		LayoutOrder = order,
		BackgroundColor3 = Theme.Panel,

		create("UICorner")({
			CornerRadius = UDim.new(0, 10),
		}),
		create("UIStroke")({
			Color = Theme.Accent,
			Thickness = 1.5,
			Transparency = 0.4,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 6),
		}),
		Widgets.label({
			Text = `SUBCLASS · {subclass.DisplayName}`,
			TextSize = 16,
			Size = UDim2.new(1, 0, 0, 20),
			Color = Theme.Accent,
			Font = Theme.TitleFont,
		}),
		Widgets.label({
			Text = subclass.Description,
			TextSize = 13,
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, 22),
		}),
		Widgets.label({
			Text = `Coming soon · level {subclass.RequiredLevel}`,
			TextSize = 13,
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, 42),
			Color = Theme.MutedText,
		}),
	})
end

local function branchColumn(branch: BranchView, order: number, props: Props): Frame
	local children: { Instance } = {}
	for index, skill in branch.Skills do
		table.insert(children, skillRow(skill, branch.Skills[index - 1], index + 1, props))
	end

	return create("Frame")({
		Name = branch.DisplayName,
		Size = UDim2.new(0, COLUMN_WIDTH, 1, 0),
		LayoutOrder = order,
		BackgroundTransparency = 1,

		create("UIListLayout")({
			Padding = UDim.new(0, 6),
		}),
		Widgets.label({
			Text = string.upper(branch.DisplayName),
			TextSize = 18,
			Size = UDim2.new(1, 0, 0, 22),
			Color = props.ClassColor,
			Font = Theme.TitleFont,
			LayoutOrder = 1,
		}),
		children,
		subclassCard(branch.Subclass, #branch.Skills + 2),
	})
end

function Module.new(props: Props): Frame
	local columns: { Instance } = {}
	for index, branch in props.Branches do
		table.insert(columns, branchColumn(branch, index, props))
	end

	return Widgets.panel({
		Name = "SkillTreePanel",
		Size = UDim2.fromOffset(Module.Size.X, Module.Size.Y),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Children = {
			create("UIScale")({
				Scale = props.Scale,
			}),
			Widgets.label({
				Text = `{string.upper(props.ClassName)} SKILLS`,
				TextSize = 28,
				Size = UDim2.new(1, -60, 0, 32),
				Color = props.ClassColor,
				Font = Theme.TitleFont,
			}),
			Widgets.label({
				Text = function()
					return `Skill points: {props.Points()}`
				end,
				TextSize = 18,
				Size = UDim2.fromOffset(220, 32),
				Position = UDim2.new(1, -280, 0, 0),
				Color = Theme.Accent,
				Font = Theme.TitleFont,
				Alignment = Enum.TextXAlignment.Right,
			}),
			create("TextButton")({
				Name = "Close",
				Size = UDim2.fromOffset(44, 44),
				Position = UDim2.new(1, 0, 0, -6),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundColor3 = Theme.Track,
				Text = "X",
				TextSize = 22,
				TextColor3 = Theme.Text,
				Font = Theme.TitleFont,
				Activated = props.OnClose,

				create("UICorner")({
					CornerRadius = UDim.new(0, 10),
				}),
			}),
			create("Frame")({
				Name = "Branches",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, HEADER_HEIGHT),
				Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, GAP),
				}),
				columns,
			}),
		},
	})
end

return Module
