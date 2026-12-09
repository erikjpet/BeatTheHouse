"""Port service yards and planted embankments between the last city street and water."""
import random
from shapely.geometry import Point, LineString
from shapely.ops import unary_union
from city_mesh import rect
from night_architecture import Lot, IRON

def build_edges(s,net,data):
    blocks=unary_union([g for g,*_ in data['land_use']])
    water=unary_union([g for g,*_ in data['water_landscape']])
    streets=unary_union([LineString(e['p']) for e in net['edges']]).buffer(6)
    tracks=LineString(net['rail']).buffer(4)
    reserved=unary_union([blocks.buffer(1),water.buffer(2),streets,tracks,*data['reservations']])
    left,top,right,bottom=net['bounds'];rng=random.Random(737)
    for z in range(top+7,bottom-4,9):
        for x in range(left+6,right-4,10):
            u=x+rng.uniform(-1.2,1.2);v=z+rng.uniform(-.8,.8)
            area=rect(u,v,8.8,7.8)
            if reserved.intersects(area):continue
            if v<top+45 and u<795:
                L=Lot(s,u,v,'#e89b58','#91bcca','North freight sidings')
                if (x+z)%5==0:
                    L.shell(0,0,8,6,5,'Factory','#88969b','#515666');L.gable(0,0,8.3,6.3,5,1.8,'#6a7980')
                else:
                    for side in [-1,1]:
                        tone=rng.choice(['#9c715b','#537e82','#886877','#71888b'])
                        L.box(side*2,0,0,3.6,2.6,7,tone)
                        for a in [-2,0,2]:L.box(side*2,2.61,a,3.4,.09,.17,'#ac9881')
                continue
            L=Lot(s,u,v,'#74bd8c','#eca970','Boundary gardens')
            if water.distance(Point(u,v))<16 and (x+z)%4==0:
                L.box(0,0,0,7,2.5,5,'#698b88');L.gable(0,0,7.4,5.4,2.5,1.6,'#8f6861')
            else:
                L.drum(0,.01,0,4.5,.32,'#344f4c',n=8)
                for a,b in [(-2,-1),(1.4,1.3)]:L.tree(a,b,3.5+rng.random()*4)
    # Buoy lanterns and navigation markers continue out to the edge of each bay.
    for i,(g,_,kind) in enumerate(data['water_landscape']):
        if kind!='water':continue
        rng=random.Random(886+i);a,b,c,d=g.bounds
        L=Lot(s,0,0,'#57e8ce','#ff946b','Harbor beacons')
        for j in range(7):
            for _ in range(30):
                u=rng.uniform(a+4,c-4);v=rng.uniform(b+4,d-4);point=Point(u,v)
                if g.buffer(-4).contains(point) and tracks.distance(point)>6 and all(point.distance(Point(m['at']))>25 for m in net['landmarks']):break
            else:continue
            L.drum(u,.05,v,.92,.7,'#b46e52',n=9);L.drum(u,.72,v,.35,1.7,'#98a8a0',n=6);L.drum(u,2.4,v,.52,.51,L.p if j%2 else L.q,'Neon',n=7)
