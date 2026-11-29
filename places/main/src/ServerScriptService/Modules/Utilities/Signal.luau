--!strict

export type Signal<T...> = {
	Connect: (self: Signal<T...>, listener: (T...) -> ()) -> () -> (),
	Fire: (self: Signal<T...>, T...) -> (),
}

local Module = {}

--[[
	Creates a signal. Connect returns a function that disconnects the
	listener. Each listener runs in its own thread, so one that errors or
	yields never stops the others.
]]
function Module.new<T...>(): Signal<T...>
	local listeners: { (T...) -> () } = {}

	local signal = {}

	function signal.Connect(_self: Signal<T...>, listener: (T...) -> ()): () -> ()
		table.insert(listeners, listener)
		return function()
			local index = table.find(listeners, listener)
			if index then
				table.remove(listeners, index)
			end
		end
	end

	function signal.Fire(_self: Signal<T...>, ...: T...)
		for _, listener in table.clone(listeners) do
			task.spawn(listener, ...)
		end
	end

	return signal
end

return Module
