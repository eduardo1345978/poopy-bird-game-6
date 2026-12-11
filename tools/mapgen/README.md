# Generátor mapy z OpenStreetMap

Z reálnych dát OpenStreetMap postaví Roblox model mapy (`maps/*.rbxmx`).

## Vloženie do Studia

1. V Exploreri **zmaž** `Baseplate` a pôvodný `SpawnLocation` (lobby so SpawnLocation je súčasťou mapy).
2. Pravé tlačidlo na **Workspace → Insert from File…** → vyber `maps/NoveMesto_A1.rbxmx`.
3. Workspace → Properties → zapni **StreamingEnabled** (načíta sa len okolie hráča).

## Nová dlaždica alebo iný výrez

```bash
# 1) stiahni dáta (S, W, N, E = juh, západ, sever, východ v stupňoch)
curl -o vyrez.osm "https://www.openstreetmap.org/api/0.6/map?bbox=W,S,E,N"
# 2) vygeneruj model
python3 tools/mapgen/osm_to_rbxmx.py vyrez.osm maps/Vyrez.rbxmx S W N E
# 3) náhľad zhora na kontrolu
python3 tools/mapgen/render_preview.py maps/Vyrez.rbxmx nahlad.png
```

Dlaždica A1 (sídlisko Malinovského / Hviezdoslavova / M. R. Štefánika):
`S=48.7515 W=17.8295 N=48.7575 E=17.8385`

Mapové dáta © OpenStreetMap contributors, licencia ODbL 1.0. Model obsahuje objekt `Credits` s týmto textom.
