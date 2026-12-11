--!strict
-- FlightConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/FlightConfig
--
-- Všetky čísla na vyváženie letu. Pri ladení meň IBA tento súbor.
-- Jednotky: rýchlosť v studoch za sekundu (1 stud ≈ 0,28 m).

local FlightConfig = {
	-- Rýchlosť
	BaseSpeed = 45, -- bežný let
	BoostMultiplier = 1.8, -- Shift / tlačidlo Boost násobí BaseSpeed
	DiveBonus = 45, -- pridaná rýchlosť pri strmom ponore (lietaš priamo nadol = plný bonus)
	VerticalSpeed = 28, -- stúpanie a klesanie (Space / Q)
	MaxSpeed = 140, -- tvrdý strop, nič nepoletí rýchlejšie

	-- Ako rýchlo sa rýchlosť mení (väčšie číslo = rýchlejšia reakcia)
	Acceleration = 2.5, -- zrýchľovanie
	Deceleration = 1.6, -- spomaľovanie (menšie = vták dlhšie „kĺže“)

	-- Natáčanie tela
	TurnResponsiveness = 18, -- ako rýchlo sa telo natočí do smeru letu
	MaxBankAngle = 35, -- maximálny náklon do zákruty v stupňoch

	-- Pristátie
	LandingRayLength = 6, -- ako ďaleko pod vtákom hľadáme zem
	LandingMaxSpeed = 30, -- držíš Dole, si blízko zeme a letíš pomalšie ako toto = pristaneš

	-- Kamera
	FovBase = 70, -- zorný uhol pri státí
	FovMax = 95, -- zorný uhol pri maximálnej rýchlosti
	FovSmoothing = 6,

	-- Anti-cheat (kontroluje server v AntiCheatService)
	AntiCheatInterval = 0.5, -- ako často server meria rýchlosť (sekundy)
	AntiCheatTolerance = 1.4, -- povolená rezerva nad MaxSpeed (lag, náraz, výbuch)
	AntiCheatStrikes = 3, -- koľko meraní po sebe musí byť podozrivých, než zasiahne
}

return FlightConfig
