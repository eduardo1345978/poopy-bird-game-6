--!strict
-- ScoreConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/ScoreConfig
--
-- Kombo: každý ďalší zásah do ComboWindow sekúnd zvýši násobič.
-- Príklad pri ComboStep = 0.25: 1. zásah ×1, 2. ×1.25, 3. ×1.5 ... až do MaxComboMultiplier.

local ScoreConfig = {
	ComboWindow = 3, -- sekundy na ďalší zásah, inak sa kombo vynuluje
	ComboStep = 0.25,
	MaxComboMultiplier = 3,

	-- Názvy v tabuľke hráčov (klávesa Tab). Roblox ju zobrazí sám z priečinka leaderstats.
	LeaderstatScore = "Body",
	LeaderstatHits = "Zásahy",
}

return ScoreConfig
