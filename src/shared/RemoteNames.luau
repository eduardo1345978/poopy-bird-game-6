--!strict
-- RemoteNames (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/RemoteNames
--
-- Jediný zoznam všetkých sieťových správ medzi klientom a serverom.
-- Server podľa neho Remotes vytvorí, klient podľa neho na ne čaká.
-- Novú správu pridávaš IBA sem, nikde inde.

local RemoteNames = {
	-- RemoteEvent: jednosmerná správa (klient -> server alebo server -> klient)
	Events = {
		"DropBomb", -- klient: "zhodil som bombu" -> server overí a vyhodnotí
		"BombHit", -- server -> klienti: zásah auta (efekty, body)
		"Fire", -- klient: "vystrelil som" -> server overí
		"MatchState", -- server -> klienti: zmena fázy zápasu
	},
	-- RemoteFunction: otázka s odpoveďou (klient sa pýta servera)
	Functions = {
		"GetPlayerData",
	},
}

return RemoteNames
