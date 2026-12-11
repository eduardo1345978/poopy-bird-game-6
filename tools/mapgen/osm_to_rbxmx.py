"""
osm_to_rbxmx.py – generátor mapy pre Poopy Bird Game 6

Z OpenStreetMap súboru (.osm) postaví Roblox model (.rbxmx), ktorý sa vloží
do Studia cez pravé tlačidlo na Workspace → Insert from File.

Čo vytvorí:
  - Ground      zem (tráva) pod celou mapou
  - Buildings   budovy podľa skutočných pôdorysov a počtu poschodí
  - Roads       cesty a chodníky podľa skutočných ulíc
  - Parking     plochy parkovísk
  - Vehicles    autá na parkoviskách (tag Car)
  - Spawns      spawny na strechách vysokých panelákov (tag PlayerSpawn)
  - ZoneCenters možné stredy finálnej zóny (tag ZoneCenter)
  - Lobby       plošina mimo mapy so SpawnLocation

Použitie:
  python3 osm_to_rbxmx.py vstup.osm vystup.rbxmx S W N E

S W N E = hranice výrezu v stupňoch (juh, západ, sever, východ).

Ako to funguje (pre učenie):
  1. Zemepisné súradnice (stupne) prepočítame na metre od stredu výrezu
     a metre na Roblox study (1 stud = 0,28 m). Sever je v Robloxe -Z.
  2. Obdĺžnikové budovy sú jeden kváder (Part).
  3. Budovy iného tvaru rozdelíme na trojuholníky („ear clipping“)
     a každý trojuholník postavíme z dvoch klinov (WedgePart).
     Klin je v Robloxe pravouhlý trojuholník, dva spolu dajú ľubovoľný trojuholník.
  4. Ulice sú ploché kvádre pozdĺž každého úseku cesty.
"""

import base64
import math
import random
import sys
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

STUD = 0.28  # metrov na jeden stud
LEVEL_HEIGHT = 3.0  # metrov na poschodie
random.seed(6)  # rovnaký vstup = rovnaká mapa (autá, farby)

# ---------------------------------------------------------------- vektory

def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def mul(a, s): return (a[0] * s, a[1] * s, a[2] * s)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))
def unit(a):
    l = length(a)
    return (a[0] / l, a[1] / l, a[2] / l)

# ---------------------------------------------------------------- XML výstup

class Writer:
    """Skladá .rbxmx súbor. Každý objekt dostane jedinečný „referent“."""

    def __init__(self):
        self.out = []
        self.ref = 0
        self.counts = {}

    def next_ref(self):
        self.ref += 1
        return f"RBX{self.ref}"

    def open(self, cls, props, ref=None):
        ref = ref or self.next_ref()
        self.counts[cls] = self.counts.get(cls, 0) + 1
        self.out.append(f'<Item class="{cls}" referent="{ref}"><Properties>{props}</Properties>')
        return ref

    def close(self):
        self.out.append("</Item>")

    def leaf(self, cls, props):
        ref = self.open(cls, props)
        self.close()
        return ref

    def text(self):
        head = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
                'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
                'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">')
        return head + "".join(self.out) + "</roblox>"


def p_name(n): return f'<string name="Name">{escape(n)}</string>'
def p_bool(k, v): return f'<bool name="{k}">{"true" if v else "false"}</bool>'
def p_float(k, v): return f'<float name="{k}">{v:.4f}</float>'
def p_color(rgb):
    r, g, b = rgb
    return f'<Color3uint8 name="Color3uint8">{(0xFF << 24) | (r << 16) | (g << 8) | b}</Color3uint8>'
def p_size(s): return f'<Vector3 name="size"><X>{s[0]:.3f}</X><Y>{s[1]:.3f}</Y><Z>{s[2]:.3f}</Z></Vector3>'
def p_tags(*tags):
    data = "\0".join(tags).encode("utf-8")
    return f'<BinaryString name="Tags">{base64.b64encode(data).decode()}</BinaryString>'
def p_cframe(pos, right=(1, 0, 0), up=(0, 1, 0), back=(0, 0, 1)):
    # Rotačná matica: stĺpce sú osi X (right), Y (up), Z (back); v XML po riadkoch
    vals = [pos[0], pos[1], pos[2],
            right[0], up[0], back[0],
            right[1], up[1], back[1],
            right[2], up[2], back[2]]
    names = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
    inner = "".join(f"<{n}>{v:.5f}</{n}>" for n, v in zip(names, vals))
    return f'<CoordinateFrame name="CFrame">{inner}</CoordinateFrame>'

MATERIAL = {"Plastic": 256, "SmoothPlastic": 272, "Concrete": 816, "Slate": 800, "Grass": 1280, "Glass": 1568}

def part_props(name, pos, size, color, material="SmoothPlastic", axes=None,
               collide=True, query=True, transparency=0.0, shadow=True, tags=()):
    right, up, back = axes or ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    props = [p_name(name), p_bool("Anchored", True), p_cframe(pos, right, up, back), p_size(size),
             p_color(color), f'<token name="Material">{MATERIAL[material]}</token>',
             p_bool("CanCollide", collide), p_bool("CanQuery", query), p_bool("CanTouch", False),
             p_float("Transparency", transparency), p_bool("CastShadow", shadow),
             '<token name="TopSurface">0</token>', '<token name="BottomSurface">0</token>']
    if tags:
        props.append(p_tags(*tags))
    return "".join(props)

# ---------------------------------------------------------------- geometria 2D

def poly_area(pts):
    a = 0.0
    for i in range(len(pts)):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % len(pts)]
        a += x1 * y2 - x2 * y1
    return a / 2

def point_in_poly(p, pts):
    x, y = p
    inside = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi:
            inside = not inside
        j = i
    return inside

def point_in_tri(p, a, b, c):
    def s(p1, p2, p3): return (p1[0] - p3[0]) * (p2[1] - p3[1]) - (p2[0] - p3[0]) * (p1[1] - p3[1])
    d1, d2, d3 = s(p, a, b), s(p, b, c), s(p, c, a)
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    return not (neg and pos)

def triangulate(pts):
    """Ear clipping: opakovane „odstrihneme ucho“ (vypuklý roh bez iných bodov vnútri)."""
    pts = list(pts)
    if poly_area(pts) < 0:
        pts.reverse()  # chceme proti smeru hodinových ručičiek
    idx = list(range(len(pts)))
    tris = []
    guard = 0
    while len(idx) > 3 and guard < 10000:
        guard += 1
        for k in range(len(idx)):
            ia, ib, ic = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = pts[ia], pts[ib], pts[ic]
            turn = (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])
            if turn <= 1e-9:
                continue  # vydutý roh, nie je ucho
            if any(point_in_tri(pts[o], a, b, c) for o in idx if o not in (ia, ib, ic)):
                continue
            tris.append((a, b, c))
            idx.pop(k)
            break
        else:
            return None  # nepodarilo sa (pokazený tvar)
    if len(idx) == 3:
        tris.append(tuple(pts[i] for i in idx))
    return tris

def min_rect(pts):
    """Najmenší otočený obdĺžnik okolo bodov: (stred, šírka, dĺžka, uhol)."""
    best = None
    for i in range(len(pts)):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % len(pts)]
        ang = math.atan2(y2 - y1, x2 - x1)
        c, s = math.cos(-ang), math.sin(-ang)
        rx = [x * c - y * s for x, y in pts]
        ry = [x * s + y * c for x, y in pts]
        w, h = max(rx) - min(rx), max(ry) - min(ry)
        if best is None or w * h < best[0]:
            cx, cy = (max(rx) + min(rx)) / 2, (max(ry) + min(ry)) / 2
            c2, s2 = math.cos(ang), math.sin(ang)
            best = (w * h, (cx * c2 - cy * s2, cx * s2 + cy * c2), w, h, ang)
    return best[1], best[2], best[3], best[4]

# ---------------------------------------------------------------- stavebné bloky

def wedge_triangle(w, folder_name, a, b, c, thickness, color, material):
    """Trojuholník a-b-c (3D body v studoch) z dvoch WedgePartov (postup EgoMoose)."""
    ab, ac, bc = sub(b, a), sub(c, a), sub(c, b)
    abd, acd, bcd = dot(ab, ab), dot(ac, ac), dot(bc, bc)
    if abd > acd and abd > bcd:
        c, a = a, c
    elif acd > bcd and acd > abd:
        a, b = b, a
    ab, ac, bc = sub(b, a), sub(c, a), sub(c, b)
    n = cross(ac, ab)
    if length(n) < 1e-6 or length(bc) < 1e-6:
        return 0
    right = unit(n)
    up = unit(cross(bc, right))
    back = unit(bc)
    height = abs(dot(ab, up))
    d1, d2 = abs(dot(ab, back)), abs(dot(ac, back))
    if height < 0.05:
        return 0
    made = 0
    if d1 > 0.05:
        w.leaf("WedgePart", part_props(folder_name, mul(add(a, b), 0.5), (thickness, height, d1), color, material,
                                        axes=(right, up, back)))
        made += 1
    if d2 > 0.05:
        w.leaf("WedgePart", part_props(folder_name, mul(add(a, c), 0.5), (thickness, height, d2), color, material,
                                        axes=(mul(right, -1), up, mul(back, -1))))
        made += 1
    return made

def flat_polygon(w, name, pts2d, y_center, thickness, color, material):
    """Plochý mnohouholník (parkovisko) alebo hranol (budova) z trojuholníkov."""
    tris = triangulate(pts2d)
    if not tris:
        return False
    for t in tris:
        a, b, c = [(p[0], y_center, -p[1]) for p in t]
        wedge_triangle(w, name, a, b, c, thickness, color, material)
    return True

# ---------------------------------------------------------------- hlavný program

PANEL_COLORS = [(232, 220, 190), (240, 205, 150), (205, 220, 235), (230, 190, 170),
                (215, 230, 200), (245, 235, 210), (200, 200, 205), (238, 214, 120)]
HOUSE_COLORS = [(225, 215, 200), (210, 190, 170), (235, 235, 230), (200, 180, 160)]
CAR_COLORS = [(200, 30, 30), (30, 60, 160), (235, 235, 235), (25, 25, 25), (140, 140, 145),
              (30, 110, 60), (220, 180, 40), (120, 30, 30), (70, 120, 180)]
ROAD_WIDTH_M = {"primary": 9, "secondary": 8, "tertiary": 7, "residential": 6.5, "unclassified": 6,
                "service": 4, "living_street": 5, "pedestrian": 4, "footway": 2, "path": 1.8,
                "cycleway": 2.2, "steps": 2, "track": 3}

def main():
    src, dst = sys.argv[1], sys.argv[2]
    S, W, N, E = map(float, sys.argv[3:7])
    lat0, lon0 = (S + N) / 2, (W + E) / 2
    m_lat = 111320.0
    m_lon = 111320.0 * math.cos(math.radians(lat0))

    def to_xy(lat, lon):  # študy: x = východ, y = sever
        return ((lon - lon0) * m_lon / STUD, (lat - lat0) * m_lat / STUD)

    half_x = (E - W) / 2 * m_lon / STUD
    half_y = (N - S) / 2 * m_lat / STUD

    root = ET.parse(src).getroot()
    nodes = {n.get("id"): to_xy(float(n.get("lat")), float(n.get("lon"))) for n in root.iter("node")}

    def inside(p, margin=0.0):
        return abs(p[0]) <= half_x + margin and abs(p[1]) <= half_y + margin

    buildings, roads, parkings = [], [], []
    for way in root.iter("way"):
        tags = {t.get("k"): t.get("v") for t in way.iter("tag")}
        refs = [nd.get("ref") for nd in way.iter("nd")]
        pts = [nodes[r] for r in refs if r in nodes]
        if len(pts) < 2:
            continue
        closed = refs[0] == refs[-1] and len(pts) >= 4
        if "building" in tags and closed:
            buildings.append((tags, pts[:-1]))
        elif tags.get("amenity") == "parking" and closed:
            parkings.append((tags, pts[:-1]))
        elif tags.get("highway") in ROAD_WIDTH_M:
            roads.append((tags, pts))

    w = Writer()
    w.open("Model", p_name("PoopyMap_NoveMesto_A1"))
    stats = {"buildings": 0, "blocks": 0, "prisms": 0, "skipped": 0, "roads": 0, "parkings": 0, "cars": 0, "spawns": 0}

    # Credits (licencia ODbL vyžaduje uviesť zdroj)
    w.leaf("StringValue", p_name("Credits") + '<string name="Value">Map data © OpenStreetMap contributors, ODbL 1.0</string>')

    # --- Zem: 2×2 dlaždice (Roblox Part má najviac 2048 studov na stranu)
    w.open("Folder", p_name("Ground"))
    gx, gy = half_x + 120, half_y + 120
    for sx in (-1, 1):
        for sy in (-1, 1):
            w.leaf("Part", part_props("Ground", (sx * gx / 2, -1, -sy * gy / 2), (gx, 2, gy), (96, 140, 70), "Grass",
                                      shadow=False))
    w.close()

    # --- Budovy
    tall = []
    w.open("Folder", p_name("Buildings"))
    for tags, pts in buildings:
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        if not inside((cx, cy)):
            continue
        area_m2 = abs(poly_area(pts)) * STUD * STUD
        levels = tags.get("building:levels", "")
        kind = tags.get("building", "yes")
        if levels.replace(".", "", 1).isdigit():
            lv = max(1, round(float(levels)))
        elif kind in ("garage", "garages", "shed", "kiosk", "carport", "roof") or area_m2 < 60:
            lv = 1
        elif kind == "apartments":
            lv = 8
        else:
            lv = 2
        height = (lv * LEVEL_HEIGHT + 1.0) / STUD
        color = random.choice(PANEL_COLORS if lv >= 5 else HOUSE_COLORS)
        name = tags.get("addr:street", "Budova") + (" " + tags["addr:housenumber"] if "addr:housenumber" in tags else "")

        center, rw, rh, ang = min_rect(pts)
        poly_a = abs(poly_area(pts))
        if rw * rh > 0 and poly_a / (rw * rh) > 0.88:
            # Takmer obdĺžnik → jeden kváder (lacné pre výkon)
            right = (math.cos(ang), 0, -math.sin(ang))
            back = (math.sin(ang), 0, math.cos(ang))
            w.leaf("Part", part_props(name, (center[0], height / 2, -center[1]), (rw, height, rh), color, "Concrete",
                                      axes=(right, (0, 1, 0), back)))
            stats["blocks"] += 1
        elif flat_polygon(w, name, pts, height / 2, height, color, "Concrete"):
            stats["prisms"] += 1
        else:
            stats["skipped"] += 1
            continue
        stats["buildings"] += 1
        if lv >= 7:
            tall.append(((center[0], center[1]), height))
    w.close()

    # --- Cesty a chodníky
    w.open("Folder", p_name("Roads"))
    for tags, pts in roads:
        hw = tags["highway"]
        width = ROAD_WIDTH_M[hw] / STUD
        small = hw in ("footway", "path", "cycleway", "steps", "pedestrian")
        color = (190, 185, 175) if small else (70, 72, 76)
        y = 0.16 if small else 0.1
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            if not (inside((x1, y1), 40) and inside((x2, y2), 40)):
                continue
            seg = math.hypot(x2 - x1, y2 - y1)
            if seg < 0.3:
                continue
            back = ((x2 - x1) / seg, 0, -(y2 - y1) / seg)
            right = (-back[2], 0, back[0])  # kolmica v rovine zeme
            # pravotočivá sústava: right × up = back
            if dot(cross(right, (0, 1, 0)), back) < 0:
                right = mul(right, -1)
            mid = ((x1 + x2) / 2, y, -(y1 + y2) / 2)
            w.leaf("Part", part_props(tags.get("name", hw), mid, (width, 0.2, seg + width * 0.5), color,
                                      "Concrete" if not small else "SmoothPlastic", axes=(right, (0, 1, 0), back),
                                      shadow=False))
            stats["roads"] += 1
    w.close()

    # --- Parkoviská + autá
    w.open("Folder", p_name("Parking"))
    car_spots = []
    for tags, pts in parkings:
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        if not inside((cx, cy)):
            continue
        if flat_polygon(w, "Parkovisko", pts, 0.12, 0.2, (85, 85, 90), "Concrete"):
            stats["parkings"] += 1
        # Miesta pre autá: mriežka v otočenom obdĺžniku parkoviska
        center, rw, rh, ang = min_rect(pts)
        stall_w, stall_l = 2.7 / STUD, 5.5 / STUD
        c, s = math.cos(ang), math.sin(ang)
        across_x = rw >= rh  # autá stoja kolmo na dlhšiu stranu
        nx = int((rw if across_x else rh) // stall_w)
        ny = int((rh if across_x else rw) // stall_l)
        for i in range(nx):
            for j in range(ny):
                u = -((rw if across_x else rh) / 2) + (i + 0.5) * stall_w
                v = -((rh if across_x else rw) / 2) + (j + 0.5) * stall_l
                lx, ly = (u, v) if across_x else (v, u)
                px, py = center[0] + lx * c - ly * s, center[1] + lx * s + ly * c
                if not point_in_poly((px, py), pts):
                    continue
                heading = ang + (math.pi / 2 if across_x else 0)
                car_spots.append((px, py, heading))
    w.close()

    random.shuffle(car_spots)
    w.open("Folder", p_name("Vehicles"))
    for px, py, heading in car_spots[:160]:
        if random.random() > 0.75:
            continue
        stats["cars"] += 1
        n = stats["cars"]
        back = (math.cos(heading), 0, -math.sin(heading))
        right = (-back[2], 0, back[0])
        if dot(cross(right, (0, 1, 0)), back) < 0:
            right = mul(right, -1)
        axes = (right, (0, 1, 0), back)
        color = random.choice(CAR_COLORS)
        body_ref = w.next_ref()
        model_props = p_name(f"Car_{n:03d}") + f'<Ref name="PrimaryPart">{body_ref}</Ref>' + p_tags("Car")
        w.open("Model", model_props)
        w.open("Part", part_props("Body", (px, 2.6, -py), (6.4, 3.2, 15.4), color, "SmoothPlastic", axes=axes),
               ref=body_ref)
        w.close()
        w.leaf("Part", part_props("Cabin", (px, 5.2, -py), (5.8, 2.2, 8.0), (40, 45, 55), "Glass", axes=axes))
        w.close()
    w.close()

    # --- Spawny na strechách vysokých panelákov (najviac 16, rozptýlené)
    tall.sort(key=lambda t: -t[1])
    chosen = []
    for (pos, h) in tall:
        if all(math.hypot(pos[0] - q[0][0], pos[1] - q[0][1]) > 150 for q in chosen):
            chosen.append((pos, h))
        if len(chosen) >= 16:
            break
    w.open("Folder", p_name("Spawns"))
    for i, (pos, h) in enumerate(chosen):
        w.leaf("Part", part_props(f"Spawn_{i + 1}", (pos[0], h + 3, -pos[1]), (4, 1, 4), (255, 255, 255), "SmoothPlastic",
                                  collide=False, query=False, transparency=1, shadow=False, tags=("PlayerSpawn",)))
        stats["spawns"] += 1
    w.close()

    # --- Stredy zóny: stred mapy a dva najvyššie paneláky
    w.open("Folder", p_name("ZoneCenters"))
    centers = [((0.0, 0.0), 0.0)] + chosen[:2]
    for i, (pos, _) in enumerate(centers):
        w.leaf("Part", part_props(f"ZoneCenter_{i + 1}", (pos[0], 5, -pos[1]), (4, 4, 4), (255, 0, 0), "SmoothPlastic",
                                  collide=False, query=False, transparency=1, shadow=False, tags=("ZoneCenter",)))
    w.close()

    # --- Lobby mimo mapy (mimo zóny), so SpawnLocation
    lobby_x = half_x + 500
    w.open("Folder", p_name("Lobby"))
    w.leaf("Part", part_props("LobbyFloor", (lobby_x, 0, 0), (160, 2, 160), (60, 60, 70), "Concrete"))
    w.leaf("SpawnLocation", part_props("LobbySpawn", (lobby_x, 1.6, 0), (12, 1, 12), (255, 210, 60), "SmoothPlastic")
           + '<int name="Duration">0</int>' + p_bool("Neutral", True))
    w.close()

    w.close()  # Model
    with open(dst, "w", encoding="utf-8") as f:
        f.write(w.text())

    print("Rozmer mapy: %.0f × %.0f studov (%.0f × %.0f m)" % (2 * half_x, 2 * half_y, 2 * half_x * STUD, 2 * half_y * STUD))
    print("Štatistika:", stats)
    print("Objekty:", w.counts)


if __name__ == "__main__":
    main()
