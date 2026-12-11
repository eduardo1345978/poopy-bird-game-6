# Poopy Bird Game 6

Multiplayerová Roblox battle royale: hráči sú vtáky nad Novým Mestom nad Váhom, bombardujú autá a bojujú o titul posledného vtáka.

Projektový plán a reporty: [Poopy Bird Game 6 – Projektový plán](https://claude.ai/artifact/BTq32yRxiLKZbzJkpdV5Sm)

## Čo je v Gite a čo v Studiu

| Kde | Čo | Kto |
| --- | --- | --- |
| **GitHub (tento repozitár)** | všetok kód: `src/server`, `src/client`, `src/shared` | hlavne Vývojár B |
| **Roblox Studio (Team Create)** | mapa, autá, modely vtákov, animácie, zvuky, UI rozloženie | hlavne Vývojár A |

Kód je v Gite, lebo tam vidíš históriu každej zmeny a AI ti môže poslať presné súbory. Mapa a modely zostávajú v Studiu, lebo sú to veľké binárne veci, ktoré sa v Gite zle porovnávajú.

## Ako sa súbory mapujú do Studia

| Priečinok v repozitári | Miesto v Roblox Studiu |
| --- | --- |
| `src/shared` | `ReplicatedStorage/Shared` |
| `src/server` | `ServerScriptService/Server` |
| `src/client` | `StarterPlayer/StarterPlayerScripts/Client` |

Prípona súboru určuje typ skriptu:

- `Meno.server.luau` → **Script** (beží na serveri)
- `Meno.client.luau` → **LocalScript** (beží u hráča)
- `Meno.luau` → **ModuleScript** (knižnica, ktorú iné skripty načítajú cez `require`)

## Kto synchronizuje kód do Studia

**Rojo spúšťa iba Vývojár A** (vlastník hry). Keďže pracujete v jednej hre cez Team Create, kód, ktorý A nahrá cez Rojo, vidí v Studiu hneď aj B. Rojo nesmú bežať u dvoch ľudí naraz, inak by si prepisovali skripty.

Postup po každom zlúčení Pull Requestu do `main`:

```bash
git checkout main
git pull
rojo serve
```

V Studiu: Plugins → Rojo → **Connect**. Keď sa skripty objavia, Rojo môžeš zastaviť (Disconnect, v termináli Ctrl+C).

Kto chce niečo vyskúšať skôr, môže skript skopírovať do Studia ručne (ModuleScript s rovnakým menom na rovnakom mieste). Pri ďalšej synchronizácii ho Rojo prepíše verziou z Gitu.

## Prvé nastavenie (raz, u Vývojára A)

1. Nainštaluj [Git](https://git-scm.com) a [VS Code](https://code.visualstudio.com).
2. Nainštaluj [Rokit](https://github.com/rojo-rbx/rokit) (správca nástrojov) a v priečinku projektu spusti `rokit install`. Nainštaluje Rojo v správnej verzii z `rokit.toml`.
3. V Roblox Studiu nainštaluj plugin **Rojo** (Toolbox → Plugins, autor rojo-rbx), alebo spusti `rojo plugin install`.
4. Naklonuj repozitár: `git clone https://github.com/eduardo1345978/poopy-bird-game-6.git`

## Každodenná práca

```bash
git pull                 # stiahni zmeny od druhého vývojára
rojo serve               # spusti synchronizáciu
```

V Studiu otvor plugin Rojo → **Connect**. Odteraz sa každá zmena súboru vo VS Code okamžite prejaví v Studiu.

Keď je úloha hotová a otestovaná:

```bash
git add .
git commit -m "B-002: FlightController – základný let"
git push
```

**Pravidlo:** skripty v `Shared`, `Server` a `Client` neupravuj priamo v Studiu. Rojo by ich pri ďalšej synchronizácii prepísal verziou z Gitu.

## Kontrola, že to funguje

V Studiu daj **Play**. V okne Output musia byť riadky:

```
[Server] Poopy Bird Game 6 beží – služieb: 1
[Client] pripravený – controllerov: 0
```

## Licencie

Mapové dáta © OpenStreetMap contributors, ODbL.
