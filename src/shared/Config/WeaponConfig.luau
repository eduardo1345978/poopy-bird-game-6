--!strict
-- WeaponConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/WeaponConfig
--
-- Vlastnosti zbraní. Každá zbraň je jeden záznam v tabuľke Weapons.
-- Ďalšiu zbraň pridáš skopírovaním záznamu a zmenou čísel.

export type Weapon = {
	DisplayName: string,
	Damage: number, -- životy na jeden zásah (Roblox postava má 100)
	FireRate: number, -- výstrelov za sekundu
	Magazine: number, -- nábojov v zásobníku
	ReloadTime: number, -- sekundy
	Range: number, -- studov
	Spread: number, -- rozptyl v stupňoch (0 = presná)
	UnlockHits: number, -- koľko zásahov áut V ZÁPASE treba na odomknutie (0 = od začiatku)
	Automatic: boolean, -- true = strieľa, kým držíš tlačidlo
}

local WeaponConfig = {
	StartingWeapon = "Pistol",

	-- Server povolí výstrel trochu skôr, ako FireRate dovoľuje,
	-- lebo správy po sieti neprichádzajú v presne rovnakých rozostupoch.
	FireRateTolerance = 0.85,

	Weapons = {
		Pistol = {
			DisplayName = "Pištoľ",
			Damage = 18,
			FireRate = 3,
			Magazine = 12,
			ReloadTime = 1.4,
			Range = 300,
			Spread = 1.2,
			UnlockHits = 0,
			Automatic = false,
		},
		SMG = {
			DisplayName = "Samopal",
			Damage = 10,
			FireRate = 10,
			Magazine = 30,
			ReloadTime = 2.0,
			Range = 220,
			Spread = 3.5,
			UnlockHits = 10,
			Automatic = true,
		},
		Sniper = {
			DisplayName = "Ostreľovačka",
			Damage = 65,
			FireRate = 0.8,
			Magazine = 4,
			ReloadTime = 2.6,
			Range = 900,
			Spread = 0.15,
			UnlockHits = 25,
			Automatic = false,
		},
	} :: { [string]: Weapon },

	-- Poradie pri prepínaní zbraní (C / „Zbraň“)
	Order = { "Pistol", "SMG", "Sniper" },
}

return WeaponConfig
