--!strict
-- RemoteNames (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/RemoteNames
--
-- Jediný zoznam všetkých sieťových správ medzi klientom a serverom.
-- Server podľa neho Remotes vytvorí, klient podľa neho na ne čaká.
-- Novú správu pridávaš IBA sem, nikde inde.
--
-- Smer šípky: kto správu posiela -> kto ju dostáva.

local RemoteNames = {
	-- RemoteEvent: jednosmerná správa
	Events = {
		-- Bombardovanie
		"DropBomb", -- klient -> server: „chcem zhodiť bombu“ (bez parametrov, polohu berie server)
		"BombHit", -- server -> všetci: dopad (poloha, normála, VehicleId alebo nil, UserId, body)

		-- Body
		"ScoreChanged", -- server -> hráč: { score, hits, combo, gained }

		-- Zbrane
		"Fire", -- klient -> server: bod, kam hráč mieri (Vector3)
		"Reload", -- klient -> server: „chcem nabiť“
		"WeaponState", -- server -> hráč: { weapon, ammo, magazine, reloading }
		"ShotFired", -- server -> všetci: odkiaľ a kam letela strela (pre efekt)

		-- Zápas
		"MatchState", -- server -> všetci: zmena fázy zápasu
	},
	-- RemoteFunction: otázka s odpoveďou (klient sa pýta servera)
	Functions = {
		"GetPlayerData",
	},
}

return RemoteNames
