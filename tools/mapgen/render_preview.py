import xml.etree.ElementTree as ET, sys
from PIL import Image, ImageDraw
r = ET.parse(sys.argv[1]).getroot()
SCALE = 0.5; OFF = 1250
img = Image.new("RGB", (int(2*OFF*SCALE), int(2*OFF*SCALE)), (96,140,70)); d = ImageDraw.Draw(img)
def tp(x,z): return ((x+OFF)*SCALE, (z+OFF)*SCALE)
order = []
for it in r.iter('Item'):
    cls = it.get('class')
    if cls not in ('Part','WedgePart'): continue
    P = it.find('Properties')
    name = P.find("string[@name='Name']").text
    cf = {c.tag: float(c.text) for c in P.find("CoordinateFrame")}
    s = P.find("Vector3[@name='size']"); sx,sy,sz = (float(s.find(a).text) for a in 'XYZ')
    col = int(P.find("Color3uint8").text) & 0xFFFFFF; rgb = ((col>>16)&255,(col>>8)&255,col&255)
    tr = float(P.find("float[@name='Transparency']").text)
    if tr >= 1 or name == 'Ground': continue
    R = [[cf['R00'],cf['R01'],cf['R02']],[cf['R10'],cf['R11'],cf['R12']],[cf['R20'],cf['R21'],cf['R22']]]
    def world(lx,ly,lz): return (cf['X']+R[0][0]*lx+R[0][1]*ly+R[0][2]*lz, cf['Y']+R[1][0]*lx+R[1][1]*ly+R[1][2]*lz, cf['Z']+R[2][0]*lx+R[2][1]*ly+R[2][2]*lz)
    if cls == 'Part':
        pts = [world(a*sx/2, 0, b*sz/2) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]
    else:
        pts = [world(0, -sy/2, -sz/2), world(0, -sy/2, sz/2), world(0, sy/2, sz/2)]
    top = max(p[1] for p in pts) + sy
    order.append((cf['Y'], [tp(p[0],p[2]) for p in pts], rgb))
order.sort(key=lambda o: o[0])
for _, poly, rgb in order: d.polygon(poly, fill=rgb)
img.save(sys.argv[2])
print("rendered", len(order))
