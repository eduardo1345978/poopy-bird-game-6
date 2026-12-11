--!strict
-- Signal (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Modules/Signal
--
-- Malý „zvonček“: jeden modul ohlási udalosť (Fire), ostatné na ňu
-- čakajú (Connect). Moduly tak o sebe nemusia vedieť navzájom.
-- Príklad: MatchService ohlási „hráč vypadol“ a ProgressionService
-- za to pripíše XP – bez toho, aby MatchService poznal ProgressionService.
--
--   local onHit = Signal.new()
--   local disconnect = onHit:Connect(function(player, points) ... end)
--   onHit:Fire(player, 10)
--   disconnect() -- prestaň počúvať

local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { _listeners: { (...any) -> () } }, Signal))

function Signal.new(): Signal
	return setmetatable({ _listeners = {} }, Signal)
end

function Signal.Connect(self: Signal, listener: (...any) -> ()): () -> ()
	table.insert(self._listeners, listener)
	return function()
		local index = table.find(self._listeners, listener)
		if index then
			table.remove(self._listeners, index)
		end
	end
end

function Signal.Fire(self: Signal, ...: any)
	-- Kópia zoznamu: poslucháč sa môže počas Fire odpojiť
	for _, listener in table.clone(self._listeners) do
		task.spawn(listener, ...)
	end
end

return Signal
