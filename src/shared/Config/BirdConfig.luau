--!strict
-- BirdConfig (ModuleScript)
-- Umiestnenie: ReplicatedStorage/Shared/Config/BirdConfig
--
-- Zoznam druhov vtákov (skinov). DÔLEŽITÉ: druhy sa líšia IBA vzhľadom.
-- Rýchlosť, životy a zbrane sú pre všetkých rovnaké (FlightConfig, WeaponConfig),
-- aby žiadny skin nebol „pay-to-win“.
--
-- Kľúč (napr. "Jay") je presne hodnota atribútu Species na modeli vtáka
-- a meno modelu v ReplicatedStorage/Assets/Birds (podľa docs/CONTRACT.md).

export type Species = {
	DisplayName: string, -- slovenský názov v hre
	Price: number, -- cena v minciach (0 = má každý)
	PrimaryColor: Color3, -- hlavná farba peria (pre ikonu v obchode a náhradný model)
	AccentColor: Color3, -- výrazná farba (škvrny, krídla)
	Description: string,
}

local BirdConfig = {
	Default = "Pigeon",

	-- Poradie v obchode
	Order = { "Pigeon", "Crow", "Rook", "Magpie", "Jay", "Seagull" },

	Species = {
		Pigeon = {
			DisplayName = "Holub",
			Price = 0,
			PrimaryColor = Color3.fromRGB(140, 145, 160),
			AccentColor = Color3.fromRGB(90, 150, 120),
			Description = "Pán sídliska. Pozná každé parkovisko.",
		},
		Crow = {
			DisplayName = "Vrana",
			Price = 250,
			PrimaryColor = Color3.fromRGB(70, 70, 75),
			AccentColor = Color3.fromRGB(30, 30, 30),
			Description = "Šedo-čierna stratégka z paneláku.",
		},
		Rook = {
			DisplayName = "Havran",
			Price = 300,
			PrimaryColor = Color3.fromRGB(25, 25, 35),
			AccentColor = Color3.fromRGB(80, 60, 140),
			Description = "Celý čierny, s fialovým leskom.",
		},
		Magpie = {
			DisplayName = "Straka",
			Price = 400,
			PrimaryColor = Color3.fromRGB(20, 20, 25),
			AccentColor = Color3.fromRGB(245, 245, 245),
			Description = "Kradne všetko, čo sa leskne.",
		},
		Jay = {
			DisplayName = "Sojka",
			Price = 500,
			PrimaryColor = Color3.fromRGB(196, 160, 140), -- ružovohnedé telo
			AccentColor = Color3.fromRGB(40, 110, 200), -- modro-čierne pruhované pierka na krídlach
			Description = "Hlučná lesná pletkárka s modrými pierkami na krídlach.",
		},
		Seagull = {
			DisplayName = "Čajka",
			Price = 600,
			PrimaryColor = Color3.fromRGB(235, 235, 235),
			AccentColor = Color3.fromRGB(150, 155, 165),
			Description = "Zablúdila od Váhu a ostala.",
		},
	} :: { [string]: Species },
}

return BirdConfig
