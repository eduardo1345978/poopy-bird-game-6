--!strict
-- BombConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/BombConfig
--
-- Čísla pre bombardovanie áut. Server ich používa na kontrolu, klient na HUD.

local BombConfig = {
	Cooldown = 0.7, -- sekundy medzi dvoma bombami jedného hráča
	SpawnOffset = 2.5, -- o koľko studov pod vtákom sa bomba objaví
	InitialDownSpeed = 8, -- počiatočná rýchlosť smerom nadol
	InheritVelocity = 0.8, -- koľko z rýchlosti vtáka si bomba „zoberie“ (0 = padá kolmo)
	GravityScale = 1, -- 1 = bežná Roblox gravitácia
	MaxLifetime = 8, -- po koľkých sekundách bomba zmizne, ak nič netrafí

	SameCarCooldown = 4, -- ten istý hráč nedostane body za to isté auto častejšie
	DefaultPointValue = 10, -- body, ak auto nemá atribút PointValue

	SplatLifetime = 25, -- ako dlho ostane fľak
	SplatSize = 3,
}

return BombConfig
