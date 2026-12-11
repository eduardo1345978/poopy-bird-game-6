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
	UnlockHits: number, -- koľko zásahov áut treba na odomknutie (0 = od začiatku)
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
		},
	} :: { [string]: Weapon },
}

return WeaponConfig
