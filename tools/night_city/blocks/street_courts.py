"""Landscape the survey's public grounds and furnish the working yards."""
import math
import random

from shapely import STRtree
from shapely.affinity import scale
from shapely.geometry import LineString, Point
from shapely.ops import unary_union

from city_mesh import parts, rect
from night_architecture import Lot
from night_plan import WIDTH

GREEN={'Hillcrest Green','Cistern Gardens','Palace Gardens','Lockside Common','Alder Allotments','Foundry Playing Field'}
PORT={'Quay Workshops','Customs House','Fish Market','Tide Engine'}
WORKS={'North Freight Depot','Boiler Works','Union Bus Garage','Glassworks Court'}

def crown_ledger(s,yard):
    usable=max(parts(yard.buffer(-1.5)),key=lambda p:p.area,default=None)
    if usable is None or usable.area<80:return
    # The landlord built to the diagonal lot line. Retain the narrow nose
    # through all three setbacks, leaving a public forecourt at street level.
    outline=scale(usable,.80,.82,origin='centroid').intersection(usable).simplify(.35)
    s.layer='Crown Ledger';s.footprints.append((outline,'Crown Ledger','core'))
    for floor,h,f,wall,roof,material in [(0,7,1,'#cb907a','#624959','Deco'),(7,6,.91,'#b99189','#564a60','Deco'),(13,4,.78,'#8cb8aa','#486873','Glass')]:
        footprint=scale(outline,f,f,origin='centroid');s.extrude(footprint,floor,floor+h,wall,roof,material)
        rim=footprint.boundary
        for ring in getattr(rim,'geoms',[rim]):
            cs=list(ring.coords)
            for a,b in zip(cs,cs[1:]):
                if math.dist(a,b)>2:s.beam((a[0],floor+h,a[1]),(b[0],floor+h,b[1]),.14,'#edb965','Neon')
    x,z=outline.representative_point().coords[0];s.pole(x,z,17,3,.43,'#f0c881',sides=7)
    s.pole(x,z,20,.8,.55,'#65e4ca','Neon',sides=8)

def fill_courts(s,data,net):
    obstacles=[g.buffer(.7) for g,*_ in s.footprints]+list(data['reservations'])
    obstacles.extend(LineString(e['p']).buffer(WIDTH[e['kind']]) for e in net['edges'])
    obstacles.extend(g.buffer(1.65) for g,*_ in data['rear_lanes'])
    obstacles.append(data['rail'][0][0].buffer(3.45))
    tree=STRtree(obstacles)
    for idx,(parcel,use,name) in enumerate(data['land_use']):
        if not name and use not in ('housing','mixed','commercial'):continue
        hits=tree.query(parcel,predicate='intersects')
        free=parcel.buffer(-1.4).difference(unary_union([obstacles[i] for i in hits]))
        if free.is_empty:continue
        if name=='Civic Exchange':
            crown_ledger(s,free);continue
        rng=random.Random(8901+idx);s.layer=name+' grounds'
        g=max(parts(free),key=lambda p:p.area,default=None)
        if g is None:continue
        corners=list(parcel.minimum_rotated_rectangle.exterior.coords)
        a,b=max(zip(corners,corners[1:]),key=lambda pair:math.dist(*pair))
        angle=math.atan2(b[1]-a[1],b[0]-a[0])
        center=parcel.centroid;ux,uz=math.cos(angle),math.sin(angle)
        def point(u,v):return (center.x+ux*u-uz*v,center.y+uz*u+ux*v)
        paper='#aaa794' if name in GREEN else '#918878'
        # Through paths, raised promenades and apron markings follow each
        # irregular boundary. Clip at buildings and keep their entrances free.
        if not name:
            # Shared back gardens occupy gaps between surveyed house rows.
            # Their entrances open onto one continuous mews through the block.
            house=use=='housing';spacing=8 if house else 12
            cap=min(7 if house else 4,max(1,round(parcel.area/(410 if house else 690))));count=0
            meadow=Lot(s,0,0,'#76a589','#dca783','Mews and pocket gardens')
            for col,row in sorted([(i,j) for i in range(-10,11) for j in range(-10,11)],key=lambda cell:math.hypot(*cell)):
                x,z=point(col*spacing+((row%2)*3),row*spacing)
                pad=rect(x,z,5.6,4.2,angle)
                if not free.covers(pad):continue
                data['reservations'].append(pad)
                if house:
                    s.slab(pad,.08,rng.choice(['#485d50','#536750','#4d6559']),'Turf')
                    if count%4==2:
                        s.box(x,.13,z,3.8,1.8,2.5,'#957b6d',angle=angle)
                        s.box(x,1.93,z,4,.28,2.7,'#65736c',angle=angle)
                    else:
                        meadow.tree(x,z,3.2+rng.random()*2.2)
                        s.box(x+uz*1.85,.12,z-ux*1.85,5.3,.61,.4,'#658363',angle=angle)
                elif count%3==0:
                    s.box(x,.05,z,5.4,.21,3.8,'#817177',angle=angle)
                    for side in [-1,1]:
                        xx,zz=x+ux*side*1.4,z+uz*side*1.4
                        s.pole(xx,zz,.24,1,.21,'#9a9fa1',sides=5)
                        s.pole(xx,zz,1.25,.18,.8,'#cb9a76',sides=8)
                else:
                    s.slab(pad,.09,'#706870','Setts')
                    for side in [-1,1]:s.box(x+side*uz,0,z-side*ux,4.4,.58,.51,'#a18077',angle=angle)
                count+=1
                if count>=cap:break
            continue
        if name in GREEN or name=='Lantern School':
            route=LineString([point(t,3.6*math.sin(t*.064)) for t in range(-120,121,3)])
            walks=route.buffer(1.25).union(parcel.buffer(-4).boundary.buffer(.68)).intersection(free)
            for path in parts(walks):s.slab(path,.05,'#8e857c' if name=='Palace Gardens' else '#728277','Ballast')
            free=free.difference(walks.buffer(.5))
        def bench(x,z):
            s.box(x,.42,z,3.2,.34,.68,'#ae8469',angle=angle)
            for side in [-1,1]:s.box(x+side*ux,.05,z+side*uz,.31,.4,.53,'#717882',angle=angle)
        # The school shares its block with a fenced, lit half court.
        if name=='Lantern School':
            for c in [g.representative_point(),g.centroid]:
                x,z=c.coords[0];court=rect(x,z,19,12,angle)
                if not free.covers(court):continue
                s.slab(court,.08,'#468480','Asphalt');inner=court.buffer(-.65)
                for v,w in zip(inner.exterior.coords,list(inner.exterior.coords)[1:]):s.beam((v[0],.13,v[1]),(w[0],.13,w[1]),.085,'#ddca9c')
                s.pole(x+ux*8,z+uz*8,0,3.8,.2,'#c49d7b',sides=5)
                s.box(x+ux*8,3.1,z+uz*8,.26,1.1,2.05,'#e6d5b9',angle=angle)
                free=free.difference(court.buffer(1));break
        spacing=8.5 if name in GREEN else 12
        for row in range(-12,13):
            for col in range(-12,13):
                u=(col+(row%2)*.5)*spacing;v=row*spacing*.79
                x,z=point(u,v)
                if name in GREEN:
                    radius=rng.uniform(1.8,3.0)
                    if not free.covers(Point(x,z).buffer(radius)):continue
                    lot=Lot(s,x,z,'#67c58a','#e6bf79',name+' grounds')
                    if name=='Alder Allotments':
                        s.box(x,.09,z,5.6,.33,3.6,'#785949',angle=angle)
                        for side in [-1,0,1]:
                            s.box(x-uz*side,.43,z+ux*side,4.7,.35,.47,rng.choice(['#7a9d66','#b19867','#5c927d']),angle=angle)
                    elif (col+row)%5==0:bench(x,z)
                    else:
                        lot.drum(0,.08,0,radius,.21,rng.choice(['#436851','#546c55','#3d6255']),n=8)
                        lot.tree(0,0,3.7+rng.random()*3.3)
                    data['reservations'].append(Point(x,z).buffer(radius))
                    continue
                pad=rect(x,z,7.6,4.6,angle)
                if not free.covers(pad):continue
                if name in PORT:
                    if name=='Fish Market' and row%2:
                        s.box(x,.08,z,6.5,2.3,3.5,'#936f70',angle=angle)
                        s.box(x,2.38,z,7.4,.45,4.2,'#59b7ab' if col%2 else '#dc9773',angle=angle)
                    else:
                        for k in [-1,1]:
                            xx,zz=x+2*k*ux,z+2*k*uz
                            s.box(xx,.1,zz,3.52,1.48,3.3,'#a37e62',angle=angle)
                            s.box(xx,1.6,zz,3.2,.22,.23,'#d0b288',angle=angle)
                elif name in WORKS:
                    if name=='Union Bus Garage':
                        s.box(x,.24,z,6.8,1.7,2.4,'#dcab64',angle=angle)
                        s.box(x,1.52,z,6.4,.69,2.5,'#67a2ab',angle=angle)
                    else:
                        s.box(x,.05,z,7.5,.13,4.55,'#555861',angle=angle)
                        s.box(x,.18,z,6.7,1.7+(row%2)*1.3,2.95,rng.choice(['#99705c','#447a80','#887588','#a58e6e']),angle=angle)
                        for side in [-1,1]:s.box(x-side*uz*1.92,.22,z+side*ux*1.92,7,.11,.14,paper,angle=angle)
                elif (col+row)%2:bench(x,z)
                if name!='Lantern School':data['reservations'].append(pad)
