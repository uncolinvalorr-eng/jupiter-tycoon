--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const StatusPanel = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/StatusPanel"
)

type StoryProps = {
	controls: {
		Cash: () -> number,
		-- Off shows the panel before the player picks a class.
		HasClass: () -> boolean,
		-- Extra duties dealt from empty classes, 0 to 3.
		ExtraDuties: () -> number,
		Level: () -> number,
		Xp: () -> number,
		-- 0 shows the max-level bar.
		XpToNext: () -> number,
		IsTouchLayout: () -> boolean,
	},
}

local function story(props: StoryProps)
	local controls = props.controls
	local firstClass = ClassCatalog.Order[1]
	local info = ClassCatalog.Classes[firstClass]

	return StatusPanel.new({
		Cash = controls.Cash,
		Class = function()
			return if controls.HasClass()
				then { Name = info.DisplayName, Color = info.Color }
				else nil
		end,
		Duties = function()
			if not controls.HasClass() then
				return {}
			end
			local count = 1
				+ math.clamp(math.floor(controls.ExtraDuties()), 0, #ClassCatalog.Order - 1)
			return table.move(ClassCatalog.Order, 1, count, 1, {})
		end,
		Level = controls.Level,
		Xp = controls.Xp,
		XpToNext = controls.XpToNext,
		IsTouchLayout = controls.IsTouchLayout,
	})
end

return {
	summary = "Cash, class, duties, and level. Desktop puts it bottom left, touch puts it top right.",
	vide = Vide,
	controls = {
		Cash = 12500,
		HasClass = true,
		ExtraDuties = 2,
		Level = 7,
		Xp = 140,
		XpToNext = 266,
		IsTouchLayout = false,
	},
	story = story,
}
