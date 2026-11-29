--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const source = Vide.source
const effect = Vide.effect

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")
const ClassPicker = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/HudSystem/Implementation/Views/ClassPicker"
)

type StoryProps = {
	controls: {
		-- How many classes other players already took, from the first in menu order.
		TakenCount: () -> number,
		OwnerName: () -> string,
		-- 1 is full size; lower values show how it shrinks on a phone.
		Scale: () -> number,
	},
}

local function story(props: StoryProps)
	local controls = props.controls

	local options = {}
	for _, classId in ClassCatalog.Order do
		local info = ClassCatalog.Classes[classId]
		table.insert(options, {
			Id = classId,
			DisplayName = info.DisplayName,
			Description = info.Description,
			Color = info.Color,
			MaxHealth = info.MaxHealth,
			WalkSpeed = info.WalkSpeed,
		})
	end

	-- Picks made in the story mark that class taken by "You", as the server would.
	local owners = source({} :: { [string]: string })
	effect(function()
		local taken: { [string]: string } = {}
		local count = math.clamp(math.floor(controls.TakenCount()), 0, #ClassCatalog.Order)
		for index = 1, count do
			taken[ClassCatalog.Order[index]] = controls.OwnerName()
		end
		owners(taken)
	end)

	return ClassPicker.new({
		Classes = options,
		Owners = owners,
		Scale = controls.Scale,
		OnPick = function(classId)
			local nextOwners = table.clone(owners())
			nextOwners[classId] = "You"
			owners(nextOwners)
		end,
	})
end

return {
	summary = "The class menu shown until the player picks. Taken classes stay listed, disabled.",
	vide = Vide,
	controls = {
		TakenCount = 1,
		OwnerName = "Builderman",
		Scale = 1,
	},
	story = story,
}
