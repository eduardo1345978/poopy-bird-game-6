--!strict
-- MatchConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/MatchConfig
--
-- Priebeh zápasu a bezpečnej zóny. Pri teste samého seba nastav MinPlayers = 1.

export type ZonePhase = {
	Hold: number, -- sekundy, kým sa zóna začne zmenšovať
	Shrink: number, -- sekundy samotného zmenšovania
	Radius: number, -- nový polomer ako časť StartRadius (0.5 = polovica)
	Damage: number, -- poškodenie za sekundu mimo zóny PO tejto fáze
}

local MatchConfig = {
	MinPlayers = 2, -- koľko hráčov treba na štart (1 = test sám so sebou)
	LobbyCountdown = 15, -- odpočet pred zápasom
	Intermission = 10, -- pauza po zápase (výsledková obrazovka)
	MaxMatchTime = 600, -- poistka: zápas skončí najneskôr po 10 minútach
	KillCreditWindow = 10, -- eliminácia sa pripíše útočníkovi, ak zasiahol v posledných X sekundách
	SpawnHeight = 60, -- výška náhradných spawnov, ak mapa nemá PlayerSpawn

	ZoneStartRadius = 900, -- studov (Roblox Part môže mať najviac 2048 na stranu)
	ZoneHeight = 1500,
	ZoneBaseDamage = 1, -- poškodenie mimo zóny pred prvým zmenšením
	ZonePhases = {
		{ Hold = 45, Shrink = 30, Radius = 0.6, Damage = 2 },
		{ Hold = 35, Shrink = 25, Radius = 0.35, Damage = 4 },
		{ Hold = 25, Shrink = 20, Radius = 0.15, Damage = 7 },
		{ Hold = 20, Shrink = 20, Radius = 0.02, Damage = 12 },
	} :: { ZonePhase },
}

return MatchConfig
