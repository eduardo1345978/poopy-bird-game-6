# Zmluva medzi Vývojárom A a B

Verzia: 1 · Stav: navrhnutá v B-001, čaká na súhlas A

A a B pracujú oddelene a spájajú ich iba tieto tagy, atribúty a mená. Kód B hľadá objekty cez `CollectionService:GetTagged("Car")` a podobne, takže A môže mapu prestavovať bez toho, aby niečo rozbil.

## Tagy a atribúty

| Objekt | Tag | Atribúty | Vytvára / používa |
| --- | --- | --- | --- |
| Zaparkované auto (Model s PrimaryPart) | `Car` | `VehicleId` (string, jedinečné), `PointValue` (number) | A / B |
| Spawn bod | `PlayerSpawn` | `Area` (string, napr. `"A1"`) | A / B |
| Pristávacia plocha | `LandingSurface` | — | A / B |
| Hranica mapy | `MapBoundary` | — | A / B |
| Stred finálnej zóny | `ZoneCenter` | `Weight` (number) | A / B |
| Model vtáka | — | `Species` (string); časti `Body`, `LeftWing`, `RightWing`, `Beak`; animácie `Idle`, `Fly`, `Land`, `Fall`, `Shoot` | A / B |

## Vlastníctvo

| Miesto | Vlastník | Kde žije |
| --- | --- | --- |
| `src/server`, `src/client`, `src/shared` | B | Git (Rojo) |
| `src/shared/Config` | B (A môže navrhovať čísla) | Git (Rojo) |
| `ReplicatedStorage/Assets/*` | A | Studio (Team Create) |
| `StarterPlayer/StarterCharacter` | A | Studio |
| `Workspace/Map`, `Vehicles`, `PlayerSpawns`, `GameZones`, `Lobby` | A | Studio |
| `StarterGui` (rozloženie UI) | B | Studio |
| `docs/` | obaja | Git |

## História zmien

| Verzia | Report | Zmena |
| --- | --- | --- |
| 1 | B-001 | prvý návrh |
