# Úlohy

Každý vývojár upravuje iba svoje riadky. Stav: `ČAKÁ` · `ROBÍ SA` · `NAPÍSANÉ` · `OTESTOVANÉ` · `CHYBA` · `ZABLOKOVANÉ` · `ČAKÁ NA SÚHLAS`

Aktuálna fáza: **1–4 (architektúra, mapa, vták, lietanie) súbežne**

## Ako je práca rozdelená

A aj B môžu pracovať naraz a nikto nemusí čakať na druhého:

- **B** testuje let na obyčajnej Roblox postave (R15). Vtáka od A potrebuje až vo fáze 3.
- **A** stavia mapu a modely v Studiu. Kód od B potrebuje až vtedy, keď chce vyskúšať lietanie nad mapou.
- Stretávajú sa iba cez `docs/CONTRACT.md` (tagy a mená) a cez reporty.

Úlohy každého robte zhora nadol. Riadok „Čaká na“ hovorí, čo musí existovať predtým.

## Vývojár A – World & Visuals

| ID | Úloha | Stav | Čaká na |
| --- | --- | --- | --- |
| A-000 | **Stála úloha:** po každom zlúčení do `main` → `git pull`, `rojo serve`, Connect, Play, Output zapísať do reportu | ČAKÁ | Rojo nainštalované |
| A-001 | Odsúhlasiť `docs/CONTRACT.md` (alebo navrhnúť zmeny) | ČAKÁ | — |
| A-001 | Vytvoriť hru BIRDPOCALYPSE (vlastník = kamarát), Team Create, dať B právo Edit | ČAKÁ | — |
| A-001 | 3 dočasné autá v `Workspace/Vehicles` (stačia farebné Party) s tagom `Car` a atribútmi `VehicleId`, `PointValue` | ČAKÁ | — |
| A-002 | Vybrať výrez Nového Mesta nad Váhom v OSM (~600 × 600 m), rozdeliť na dlaždice A1, A2… | ČAKÁ | — |
| A-003 | Dlaždica A1: panelákové bloky, cesty, parkovisko, 5–10 spawnov `PlayerSpawn` | ČAKÁ | A-002 |
| A-004 | Model holuba podľa zmluvy (`Body`, `LeftWing`, `RightWing`, `Beak`, atribút `Species`) | ČAKÁ | — |
| A-005 | Animácie holuba: `Idle`, `Fly`, `Land`, `Fall`, `Shoot` | ČAKÁ | A-004 |
| A-006 | Detailnejšie autá (3 typy) ako znovupoužiteľné modely | ČAKÁ | A-003 |
| A-007 | Efekt dopadu „bomby“ (častica + fľak) v `ReplicatedStorage/Assets/VFX` | ČAKÁ | — |

## Vývojár B – Gameplay & Engineering

| ID | Úloha | Stav | Čaká na |
| --- | --- | --- | --- |
| B-001 | Architektúra, Rojo projekt, Main skripty, RemoteService | NAPÍSANÉ | test v Studiu |
| B-002 | Letový systém: FlightConfig, InputController, FlightController, CameraController (PC, mobil, gamepad) | NAPÍSANÉ | test v Studiu |
| B-003 | Bombardovanie: BombController (klient) + BombService (server overuje zásah, cooldown) | NAPÍSANÉ | test: A-000 + A-001 autá |
| B-004 | Body a kombo: ScoreService, leaderstats, HUD | NAPÍSANÉ | test v Studiu |
| B-005 | Let na modeli holuba (StarterCharacter), napojenie animácií | ČAKÁ | A-004, A-005 |
| B-006 | Ochrana proti podvádzaniu pri lete (kontrola rýchlosti na serveri) | NAPÍSANÉ | test v Studiu |
| B-007 | Prvá zbraň: WeaponConfig, WeaponController, WeaponService | NAPÍSANÉ | test v Studiu (2 hráči) |
| B-008 | Eliminácie, spectator, MatchService (lobby, odpočet, víťaz) | ČAKÁ | test B-002 až B-007 |
| B-009 | ZoneService: zmenšujúca sa bezpečná zóna | ČAKÁ | B-008, A-003 `ZoneCenter` |
| B-010 | Odomykanie zbraní za zásahy + automatická zbraň | ČAKÁ | B-007 otestované |
| B-011 | PlayerDataService: ukladanie XP a meny (DataStore) | ČAKÁ | B-008 |
