"""Build the scenery visible beyond the playable street survey at overview scale."""
import math
import random

from PIL import Image, ImageDraw
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from shapely.ops import nearest_points, substring

from city_mesh import parts, rect
from outer_wards import populate_wards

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


def vessel(scene, x, z, angle, cargo):
    c, s = math.cos(angle), math.sin(angle)
    def pos(u,v):
        return x+u*c-v*s,z+u*s+v*c
    def deck(u,y,v,w,h,d,color,mat='Paint'):
        px,pz=pos(u,v)
        scene.box(px,y,pz,w,h,d,color,angle=angle,mat=mat)
    size = 1 if cargo else .66
    hull=Polygon([pos(u*size,v*size) for u,v in
                  [(-13,-3.6),(7,-3.6),(12,-2.4),(15,0),(12,2.4),(7,3.6),(-13,3.6)]])
    scene.extrude(hull,-.16,.84,'#a26462','#667983')
    scene.extrude(hull,.84,1.05,'#d2af84','#787f82')
    if cargo:
        for i in range(3):
            for j in (-1,1):
                deck(-4+i*4.3,1.05,j*1.45,4,1.95,2.5,('#a7615e','#4f8889','#b38c59')[(i+j)%3])
        deck(-10,1.05,0,4,2.45,5.9,'#d3c3a7',mat='Wharf sash')
        deck(-10,3.50,0,4.7,.28,6.15,'#75878b')
    else:
        deck(-1,1.05,0,10.8,1.8,3.8,'#ced5ca',mat='Broadcast glass')
        deck(-1,2.85,0,11.2,.25,4.15,'#b2cac7')
        deck(2,3.08,0,3.3,1.2,2.7,'#ced5ca',mat='Glass')
        deck(-3,3.1,0,1.4,1.2,1,'#d89961')
    for side,col in ((-1,'#ff8683'),(1,'#7be0b0')):
        deck(5*size,1.08,side*3.3*size,.65,.26,.4,col,'Neon')


def working_harbor(scene, sea, land, core):
    # Keep quays tied to the real bank and reserve water around working vessels.
    moorings = []
    for basin in parts(sea):
        rim=basin.exterior
        for step in range(41,int(rim.length)-16,83):
            p=rim.interpolate(step)
            dist=core.distance(p)
            if dist<22 or dist>650 or land.distance(p)>.2:
                continue
            a,b=rim.interpolate(step-5),rim.interpolate(step+5)
            heading=math.atan2(b.y-a.y,b.x-a.x)
            nx,nz=-math.sin(heading),math.cos(heading)
            if not sea.contains(Point(p.x+nx*5,p.y+nz*5)):
                nx,nz=-nx,-nz
            def site(depth,along=0):
                return p.x+nx*depth+math.cos(heading)*along,p.y+nz*depth+math.sin(heading)*along
            apron=rect(*site(10),5.5,23,heading)
            berth=rect(*site(21,7),32,9,heading)
            if apron.intersects(core) or not sea.covers(berth):
                continue
            scene.layer=f'Wharf {int(p.x)} {int(p.y)}'
            scene.extrude(apron,.1,1.0,'#5f5e64','#998576','Deck boards')
            for depth in (3,11,19):
                for along in (-2.5,2.5):
                    px,pz=site(depth,along)
                    scene.pole(px,pz,-.1,2.2,.35,'#6b625b',sides=6)
                    scene.pole(px,pz,2.1,.28,.39,'#d5be90',sides=6)
            # The T-head provides moorings parallel to the channel.
            px,pz=site(21)
            scene.box(px,.2,pz,29,.83,4.3,'#8e8077',angle=heading,mat='Deck boards')
            for along in (-12,12):
                px,pz=site(21,along)
                scene.pole(px,pz,.9,2.8,.18,'#77878c',sides=6)
                scene.pole(px,pz,3.7,.4,.28,'#7cd0ba','Neon',sides=6)
            px,pz=site(27)
            if sea.covers(rect(px,pz,31,9,heading)):
                vessel(scene,px,pz,heading,len(moorings)%3!=0)
            moorings.append(p)
    # Ferries turn along oval courses clear of quays, the surveyed city and land.
    index=0
    water=sea.buffer(-60)
    for area in sorted(parts(water),key=lambda part:part.distance(core)):
        stretch=area.intersection(core.buffer(330))
        if stretch.is_empty:
            continue
        for patch in parts(stretch):
            p=nearest_points(patch,core.centroid)[0]
            if not sea.covers(p.buffer(40)) or core.distance(p)<40:
                continue
            def voyage(t,phase=index*.9):
                a=math.tau*t/24+phase
                return ((26*math.cos(a),.07*math.sin(3*a),8*math.sin(a)),
                        -math.atan2(8*math.cos(a),-26*math.sin(a)))
            scene.moving('Outer estuary ferry '+str(index),(p.x,0,p.y),(0,1,0),voyage)
            vessel(scene,p.x,p.y,0,False)
            index+=1
        if index>=4:
            break


def build_outskirts(scene, net, data):
    core = box(*net['bounds'])
    l, t, r, b = core.bounds
    frame = box(l-APRON,t-APRON,r+APRON,b+APRON)
    net['terrainBounds'] = list(frame.bounds)
    apron = frame.difference(core)
    sea = outer_water(data,core,frame)
    land = apron.difference(sea)
    scene.layer = 'Outer harbor and terraces'
    scene.slab(apron,-.11,'#455161','Ballast')
    water_texture = Image.new('RGB',(128,128),'#113750')
    brush = ImageDraw.Draw(water_texture)
    ripples = random.Random(871)
    for _ in range(42):
        x,z = ripples.randrange(128),ripples.randrange(128)
        brush.line((x,z,x+ripples.randrange(2,10),z-1), fill=ripples.choice(['#1a4459','#235167']))
    scene.image('Outer estuary', water_texture)
    scene.slab(sea,-.085,'#ffffff','Outer estuary')
    shore = sea.boundary.buffer(1.3).intersection(land)
    scene.slab(shore,-.06,'#536a72','Ballast')

    # Match the tangent at each street mouth before adding the outer service roads.
    streets = []
    marked = []
    for edge in net['edges']:
        pts = edge['p']
        for a, inside in [(pts[0],pts[1]), (pts[-1],pts[-2])]:
            if core.boundary.distance(Point(a)) > .12:
                continue
            dx, dz = a[0]-inside[0], a[1]-inside[1]
            length = math.hypot(dx,dz)
            if length > .01:
                road=LineString([a,(a[0]+1100*dx/length,a[1]+1100*dz/length)])
                marked.append((road,len(streets)))
                streets.append(road.buffer(4.2))
    x0,z0,x1,z1 = map(int,frame.bounds)
    for x in range(x0-80,x1+100,82):
        line = [(x+12*math.sin(z/127+x*.008),z) for z in range(z0-40,z1+61,40)]
        road=LineString(line)
        if ((x-x0+80)//82)%3==1:
            marked.append((road,len(streets)))
        streets.append(road.buffer(2.8))
    for z in range(z0-80,z1+100,68):
        line = [(x,z+10*math.sin(x/135+z*.015)) for x in range(x0-40,x1+61,40)]
        road=LineString(line)
        if ((z-z0+80)//68)%3==0:
            marked.append((road,len(streets)))
        streets.append(road.buffer(2.3))
    roads = unary_union(streets).intersection(land)
    scene.slab(roads.buffer(.9).intersection(land),-.045,'#85919b','Concrete')
    scene.slab(roads,-.022,'#435971','Asphalt')
    # End lane paint at intersections; the curb and pavement follow the same polygons.
    from shapely.strtree import STRtree
    street_index=STRtree(streets)
    nearby=land.intersection(core.buffer(340))
    scene.layer='Outer lane markings'
    for road,owner in marked:
        segment=road.intersection(nearby)
        if segment.is_empty:
            continue
        crossings=unary_union([streets[i] for i in street_index.query(segment,predicate='intersects') if i!=owner])
        for line in getattr(segment,'geoms',[segment]):
            if line.geom_type!='LineString':
                continue
            stripes=[substring(line,offset,min(offset+4,line.length)).buffer(.16,cap_style='flat')
                     for offset in range(1,int(line.length),9)]
            paint=unary_union(stripes).difference(crossings.buffer(.7)).intersection(land)
            scene.slab(paint,.003,'#ad9b88')
    populate_wards(scene,land.difference(roads.buffer(1.3)),core,sea)
    working_harbor(scene,sea,land,core)
