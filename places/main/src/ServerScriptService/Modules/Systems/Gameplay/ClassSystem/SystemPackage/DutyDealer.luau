--!strict

-- A team member and the class they play. Key identifies them: a Player in the
-- game, anything comparable in a spec.
export type Member<K> = {
	Key: K,
	Class: string,
}

local Module = {}

--[[
	Decides who holds each class's duty.

	A member always holds their own class's duty. The duty of a class nobody
	plays goes to its previous holder when they are still a member, and
	otherwise to the member with the fewest extra duties, ties broken at
	random. Then duties move from the most loaded member to the least until
	no member holds more than one extra duty above another, moving as few as
	possible so holders stay put.

	Returns each duty's holder keyed by class. With no members, no duty has a
	holder.
]]
function Module.deal<K>(
	classes: { string },
	members: { Member<K> },
	previous: { [string]: K },
	random: Random
): { [string]: K }
	local holders: { [string]: K } = {}
	if #members == 0 then
		return holders
	end

	local dealtTo: { [K]: { string } } = {}
	for _, member in members do
		holders[member.Class] = member.Key
		dealtTo[member.Key] = {}
	end

	local function deal(class: string, key: K)
		holders[class] = key
		table.insert(dealtTo[key], class)
	end

	local unheld: { string } = {}
	for _, class in classes do
		if holders[class] ~= nil then
			continue
		end

		local previousHolder = previous[class]
		if previousHolder ~= nil and dealtTo[previousHolder] ~= nil then
			deal(class, previousHolder)
		else
			table.insert(unheld, class)
		end
	end

	for _, class in unheld do
		local fewest = math.huge
		local candidates: { K } = {}
		for _, member in members do
			local count = #dealtTo[member.Key]
			if count < fewest then
				fewest = count
				candidates = { member.Key }
			elseif count == fewest then
				table.insert(candidates, member.Key)
			end
		end
		deal(class, candidates[random:NextInteger(1, #candidates)])
	end

	while true do
		local most = members[1].Key
		local least = members[1].Key
		for _, member in members do
			if #dealtTo[member.Key] > #dealtTo[most] then
				most = member.Key
			end
			if #dealtTo[member.Key] < #dealtTo[least] then
				least = member.Key
			end
		end
		if #dealtTo[most] - #dealtTo[least] <= 1 then
			break
		end

		deal(table.remove(dealtTo[most]) :: string, least)
	end

	return holders
end

return Module
