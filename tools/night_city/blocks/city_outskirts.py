"""Build the scenery visible beyond the playable street survey at overview scale."""
import math
import random

from PIL import Image, ImageDraw
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from shapely.prepared import prep

from city_mesh import rect

# Includes the ground footprint at the lowest camera pitch and a sideways view.
APRON = 1180


def outer_water(data, core, frame):
    """Carry each surveyed inlet through the matching side of the map."""
    basins = unary_union([g for g, _, kind in data['water_landscape'] if kind == 'water'])
    left, top, right, bottom = core.bounds
    corners = [(left, top), (right, top), (right, bottom), (left, bottom)]
    water = []
    for i, a in enumerate(corners):
        b = corners[(i + 1) % 4]
        side = LineString([a, b])
        ux, uz = (b[0]-a[0])/side.length, (b[1]-a[1])/side.length
        cut = side.intersection(basins)
        for segment in getattr(cut, 'geoms', [cut]):
            if segment.geom_type != 'LineString' or segment.is_empty:
                continue
            banks = []
            for end in (segment.coords[0], segment.coords[-1]):
                along = side.project(Point(end))
                at_corner = along < .01 or side.length-along < .01
                bank = []
                for distance in range(0, APRON+51, 50):
                    bend = 0 if at_corner else 32*math.sin(distance/90) + 17*math.sin(distance/45)
                    bank.append((end[0]+uz*distance+ux*bend, end[1]-ux*distance+uz*bend))
                banks.append(bank)
            water.append(Polygon(banks[0]+list(reversed(banks[1]))))
        if basins.covers(Point(a)):
            dx = -APRON if a[0] == left else APRON
            dz = -APRON if a[1] == top else APRON
            water.append(box(min(a[0],a[0]+dx),min(a[1],a[1]+dz),max(a[0],a[0]+dx),max(a[1],a[1]+dz)))
    return unary_union(water).intersection(frame)


def build_outskirts(scene, net, data):
    core = box(*net['bounds'])
    l, t, r, b = core.bounds
    frame = box(l-APRON,t-APRON,r+APRON,b+APRON)
    net['terrainBounds'] = list(frame.bounds)
    apron = frame.difference(core)
    sea = outer_water(data,core,frame)
    land = apron.difference(sea)
    scene.layer = 'Outer harbor and terraces'
    scene.slab(apron,-.11,'#343746')
    water_texture = Image.new('RGB',(128,128),'#113750')
    brush = ImageDraw.Draw(water_texture)
    ripples = random.Random(871)
    for _ in range(42):
        x,z = ripples.randrange(128),ripples.randrange(128)
        brush.line((x,z,x+ripples.randrange(2,10),z-1), fill=ripples.choice(['#1a4459','#235167']))
    scene.image('Outer estuary', water_texture)
    scene.slab(sea,-.085,'#ffffff','Outer estuary')
    shore = sea.boundary.buffer(1.3).intersection(land)
    scene.slab(shore,-.06,'#536a72')

    # Match the tangent at each street mouth before adding the outer service roads.
    streets = []
    for edge in net['edges']:
        pts = edge['p']
        for a, inside in [(pts[0],pts[1]), (pts[-1],pts[-2])]:
            if core.boundary.distance(Point(a)) > .12:
                continue
            dx, dz = a[0]-inside[0], a[1]-inside[1]
            length = math.hypot(dx,dz)
            if length > .01:
                streets.append(LineString([a,(a[0]+1100*dx/length,a[1]+1100*dz/length)]).buffer(4.2))
    x0,z0,x1,z1 = map(int,frame.bounds)
    for x in range(x0-80,x1+100,82):
        line = [(x+12*math.sin(z/127+x*.008),z) for z in range(z0-40,z1+61,40)]
        streets.append(LineString(line).buffer(2.8))
    for z in range(z0-80,z1+100,68):
        line = [(x,z+10*math.sin(x/135+z*.015)) for x in range(x0-40,x1+61,40)]
        streets.append(LineString(line).buffer(2.3))
    roads = unary_union(streets).intersection(land)
    scene.slab(roads.buffer(.9).intersection(land),-.045,'#626068')
    scene.slab(roads,-.022,'#3d3948')
    lots = prep(land.difference(roads.buffer(2.0)))
    rng = random.Random(71211)
    for z in range(z0+12,z1-10,29):
        for x in range(x0+12,x1-10,34):
            px, pz = x+rng.uniform(-5,5), z+rng.uniform(-5,5)
            w, d = rng.uniform(12,24), rng.uniform(8,17)
            if not lots.covers(rect(px,pz,w+1,d+1)):
                continue
            scene.layer = f'Outer blocks {x//160} {z//160}'
            if px < l:
                h = rng.uniform(4,10)
                scene.extrude(rect(px,pz,w,d),0,h,rng.choice(['#a09699','#888f99','#9d8791']),'#555062','Tenement')
                scene.box(px-w*.22,h,pz,w*.32,1.4,d*.55,'#606072')
            elif pz > b or pz < t:
                h = rng.uniform(3,7)
                scene.extrude(rect(px,pz,w,d),0,h,'#81929c','#596674','Factory')
                scene.box(px,h,pz,w*.6,1.3,d*.28,'#76818a')
            else:
                h = rng.uniform(3,6)
                scene.extrude(rect(px,pz,w,d),0,h,'#98858c','#524f60','Brick')
    # Muted navigation lights and mooring dolphins mark the outer channels.
    scene.layer = 'Outer channel lights'
    water_lots = prep(sea)
    for z in range(z0+18,z1,41):
        for x in range(x0+18,x1,57):
            p = Point(x,z)
            if water_lots.contains(p) and shore.distance(p) < 25:
                scene.pole(x,z,0,2,.4,'#776a67',sides=5)
                scene.pole(x,z,2,.5,.38,'#6aaba1','Neon',sides=5)
