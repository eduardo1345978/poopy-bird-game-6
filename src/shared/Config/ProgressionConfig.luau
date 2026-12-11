--!strict
-- ProgressionConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/ProgressionConfig
--
-- Trvalý postup hráča (ukladá sa do DataStore): XP, úroveň, mince, štatistiky.
-- Mince budú na kozmetiku (skiny, klobúky) – nikdy nie na silnejšie zbrane.

local ProgressionConfig = {
	DataStoreName = "PlayerData_v1", -- zmena mena = všetci začnú od nuly
	AutosaveInterval = 120, -- sekundy

	XpPerCarHit = 2,
	XpPerElimination = 25,
	XpPerWin = 100,
	CoinsPerElimination = 10,
	CoinsPerWin = 50,

	-- Úroveň = floor(odmocnina(XP / XpPerLevel)) + 1
	-- 0 XP = 1, 100 XP = 2, 400 XP = 3, 900 XP = 4 ... každá ďalšia je ťažšia
	XpPerLevel = 100,
}

return ProgressionConfig
