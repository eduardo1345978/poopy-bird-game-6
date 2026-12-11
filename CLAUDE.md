# Pravidlá pre AI vývojárov projektu Poopy Bird Game 6

Tento súbor si prečíta každá AI na začiatku každej session. Na projekte pracujú dve AI, každá s jedným človekom:

- **Vývojár A – World & Visuals:** mapa, budovy, autá, modely vtákov, animácie, efekty, zvuky, optimalizácia mapy.
- **Vývojár B – Gameplay & Engineering:** let, zbrane, bombardovanie, body, battle royale, UI logika, DataStore, server.

Ľudia sa učia programovať: každý krok vysvetľuj (čo robí a prečo), nielen výsledok. Odpovedaj po slovensky.

## Na začiatku každej session

1. `git pull`
2. Prečítaj `docs/TASKS.md` – kto čo robí a čo je zablokované.
3. Prečítaj `docs/CONTRACT.md` – zmluva tagov, atribútov a mien medzi A a B.
4. Prečítaj najnovší report druhého vývojára v `docs/reports/`.
5. Opýtaj sa človeka, či je Vývojár A alebo B (ak to nie je jasné z konverzácie).

## Synchronizácia kódu do Studia

Rojo spúšťa iba Vývojár A. Ak si AI Vývojára A a v `main` pribudol nový kód od B, ako prvé človeka preveď: `git checkout main`, `git pull`, `rojo serve`, v Studiu Rojo → Connect, Play a skopírovať Output. Výsledok zapíš do svojho reportu, aby B vedel, či jeho kód funguje.

## Počas práce

- Pracuj na vlastnej vetve: `a/<úloha>` alebo `b/<úloha>`, napr. `b/flight-controller`. Do `main` sa dostane zmena iba cez Pull Request.
- Upravuj iba súbory svojej roly (vlastníctvo je v `docs/CONTRACT.md`). Ak potrebuješ zmenu v cudzom súbore, napíš ju do reportu ako požiadavku.
- `docs/CONTRACT.md` nemeň potichu. Zmenu navrhni v reporte a v `TASKS.md` ju označ `ČAKÁ NA SÚHLAS`. Platí, až keď ju druhý vývojár potvrdí vo svojom reporte.
- Čísla na vyváženie patria do `src/shared/Config/*Config.luau`, nie priamo do kódu.
- Server rozhoduje o zásahoch, poškodení a bodoch. Klient iba žiada.
- Žiadne obrovské skripty: jeden ModuleScript = jedna úloha.

## Na konci každej úlohy

1. Napíš report do `docs/reports/<A|B>-<číslo>.md` podľa `docs/reports/TEMPLATE.md`.
2. Aktualizuj svoj riadok v `docs/TASKS.md`.
3. `git add`, `git commit -m "<A|B>-<číslo>: <názov>"`, `git push`, otvor Pull Request.
4. Človeku povedz, čo má otestovať v Studiu.

## Poctivosť

- Stav úlohy je iba `NAPÍSANÉ` (kód existuje), `OTESTOVANÉ` (človek potvrdil v Studiu) alebo `CHYBA` (s textom z Output).
- Nikdy netvrď, že druhý vývojár niečo dokončil, ak to nie je v jeho reporte alebo v `main`.
- Kód nevieš spustiť v Roblox Studiu. Bez potvrdenia človeka nepíš „funguje“.
