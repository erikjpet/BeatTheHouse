"""Give the surveyed parcels frontage, occupants and civic night lighting."""
import math
import random
from collections import defaultdict
from shapely import union_all, maximum_inscribed_circle
from shapely.geometry import LineString, Point
from shapely.strtree import STRtree
from city_mesh import rect

# Programs share fabrication materials. Each parcel varies its bays, orientation,
# use, roofline and colour from the streets on its boundary.
PROGRAMS = {
    'housing': [('Wash Court','laundry','#78dbc4'),('Winter Gardens','glass','#76cb86'),('Radio Row','radio','#f3a65c'),('Lantern Mews','lantern','#f7b78e')],
    'commercial': [('Night Market','market','#ff6099'),('Picture House','screen','#a59aff'),('Ticket Arcade','arcade','#ffbf62'),('Flower Market','glass','#72daa9')],
    'employment': [('Machine Yard','pipes','#f2774c'),('Dispatch Yard','freight','#ffbd57'),('Signal Works','radio','#6bbbe0'),('Glass Kilns','glass','#ee8e72')],
    'quayside': [('Net Loft','laundry','#69d9ce'),('Bonded Stores','freight','#e79565'),('Pilot Station','radio','#82d6fe'),('Quay Market','market','#ed8186')],
    'mixed': [('Penny Arcade','arcade','#f0a74e'),('Lantern Court','lantern','#f2779d'),('Wireless Exchange','radio','#83b8f4'),('Print Yard','screen','#c196ef'),('Supper Market','market','#e88c73')],
    'green': [('Garden Pavilion','glass','#74c9a3'),('Lantern Walk','lantern','#ffcc8a')],
    'civic': [('Public Arcade','arcade','#7ccbcc'),('Station Court','lantern','#e7ba78')],
}
CIVIC = {'North Freight Depot':'freight','Union Bus Garage':'freight','Fish Market':'market','Quay Workshops':'pipes',
         'Customs House':'lantern','Lantern School':'lantern','Civic Exchange':'arcade','Glassworks Court':'glass',
         'Tide Engine':'pipes','Boiler Works':'pipes','Cistern Gardens':'glass','Alder Allotments':'glass',
         'Foundry Playing Field':'market','Palace Gardens':'lantern','Lockside Common':'lantern','Hillcrest Green':'glass'}

def outfit(s,x,z,a,style,accent,bays,rng):
    c,v=math.cos(a),math.sin(a)
    def pos(u,d):return x+c*u-v*d,z+v*u+c*d
    def box(u,h,d,w,ht,dp,col,mat='Paint'):
        xx,zz=pos(u,d);s.box(xx,h,zz,w,ht,dp,col,angle=a,mat=mat)
    def beam(u,h,d,U,H,D,r,col,mat='Paint'):
        xx,zz=pos(u,d);X,Z=pos(U,D);s.beam((xx,h,zz),(X,H,Z),r,col,mat)
    def post(u,d,h,r,col):box(u,0,d,r,h,r,col)
    width=bays*2.8
    box(0,.02,0,width+1,.17,4.9,'#525363')
    if style in ('market','arcade'):
        for i in range(bays):
            u=(i-(bays-1)/2)*2.8
            for d in [-1.55,1.55]:post(u-1.25,d,3,.18,'#7c6372')
            box(u,.55,.5,2.35,.7,1.35,'#b3806a');box(u,2.75,0,2.78,.42,3.8,accent if i%2==0 else '#e4cbb3')
            box(u,2.67,1.92,2.62,.22,.12,accent,'Neon')
            for j in [-.6,0,.6]:box(u+j,1.25,.5,.42,.32,.52,rng.choice(['#ad9465','#a25a70','#699884']))
    elif style=='glass':
        box(0,.2,0,width,2.45,3.5,'#437979')
        for d in [-1.67,1.67]:
            beam(-width/2,2.5,d,width/2,2.5,d,.14,accent,'Neon')
            for i in range(bays+1):
                u=-width/2+i*2.8;beam(u,.3,d,u,2.6,d,.1,'#b1c5b7');beam(u,2.6,d,u,3.75,0,.12,'#b1c5b7')
        beam(-width/2,3.75,0,width/2,3.75,0,.15,accent)
    elif style=='laundry':
        for u in [-width/2,width/2]:post(u,0,4.2,.22,'#ad8980')
        beam(-width/2,4,0,width/2,3.9,0,.07,'#aaa3ad')
        for i in range(bays):box((i-(bays-1)/2)*2.75,2.3,0,1.7,1.6,.10,rng.choice([accent,'#c693a5','#ded5ad']))
        box(0,.2,1.4,width*.62,.7,.65,'#8b7372')
    elif style=='freight':
        for i in range(bays):
            u=(i-(bays-1)/2)*2.8;top=2 if i%3 else 3.8
            box(u,.18,0,2.67,top,3.9,rng.choice(['#a36860','#688493','#86718a']))
            for k in [-.7,0,.7]:box(u+k,.25,1.98,.13,top-.22,.11,'#c19575')
        box(0,2.04,-1.96,width*.7,.17,.14,accent,'Neon')
    elif style=='pipes':
        for i in range(bays):
            u=(i-(bays-1)/2)*2.8;xx,zz=pos(u,0);h=2.6+(i%3)*.7
            s.pole(xx,zz,.2,h,1.12,'#7d6668',sides=10);s.pole(xx,zz,h+.12,.26,1.14,accent,'Neon',sides=10)
            beam(u,h+.4,0,u,h+.4,-1.8,.23,'#ce926e');beam(u,h+.4,-1.8,u,.4,-1.8,.24,'#ce926e')
    elif style=='screen':
        for u in [-width*.36,width*.36]:post(u,0,5.5,.42,'#856577')
        box(0,3.2,0,width,4.2,.6,'#362c4a')
        for i in range(bays):box((i-(bays-1)/2)*2.7,3.8,.34,.86,1.1+i%3,.12,accent,'Hologram')
        box(0,7.1,0,width,.2,.8,accent,'Neon')
    elif style=='radio':
        box(0,.2,0,width,2.25,3.5,'#677280')
        for u in [-width*.27,width*.27]:
            beam(u,2.45,0,u*.8,7,0,.16,'#bab2a4');beam(u*.8,6,0,u*.8,8.4,0,.11,accent,'Neon')
            for h in [5.6,6.4,7.2]:beam(u*.8-1,h,0,u*.8+1,h,0,.09,accent)
    else:
        for u in [-width/2,width/2]:post(u,0,4.5,.22,'#847487')
        for i in range(bays):
            u=(i-(bays-1)/2)*2.8;h=3.5+.15*abs(u)
            beam(u-1.4,h+.12,0,u+1.4,h-.04,0,.07,'#9e8c98')
            xx,zz=pos(u,0);s.pole(xx,zz,h-.98,.92,.48,accent,'Neon',sides=6)
        box(0,.53,1.2,width*.66,.25,.7,'#ab907f')

def dress_blocks(s,data,net):
    roads=[LineString(e['p']) for e in net['edges']]
    streets=STRtree(roads)
    obstacles=[g.buffer(.9) for g,_,_ in data['footprints']]
    obstacles += [g.buffer(2) for g,*_ in data['landmarks']]
    obstacles += [g.buffer(1.8) for g,*_ in data['rear_lanes']]
    obstacles += [g.buffer(3.4) for g,*_ in data['rail']]
    obstacles += [g for g,_,k in data['water_landscape'] if k in ('water','sand')]
    obstacles += [r.buffer({'arterial':7,'east':5.5,'west':5.5,'collector':5,'foot':2.1}.get(e['kind'],3.3)) for r,e in zip(roads,net['edges'])]
    obstacles += [Point(v['door']).buffer(4) for v in net['venues']]
    tree=STRtree(obstacles);names=defaultdict(int);blocks=[]
    for i,(parcel,use,site) in enumerate(data['land_use']):
        seed=random.Random(12037+i*1877);near=int(streets.nearest(parcel.representative_point()))
        street=net['edges'][near]['name'];program,kind,color=seed.choice(PROGRAMS[use]);kind=CIVIC.get(site,kind)
        title=site or street.rsplit(' ',1)[0]+' '+program
        names[title]+=1
        if names[title]>1:title+=f' {names[title]}'
        hits=tree.query(parcel,predicate='intersects')
        free=parcel.buffer(-1.1).difference(union_all([obstacles[j] for j in hits]))
        candidates=sorted((p for p in getattr(free,'geoms',[free]) if p.area>15),key=lambda p:-p.area)
        placed=0;focus=parcel.representative_point()
        for area in candidates:
            bounds=area.bounds;pts=[area.representative_point()]
            pts += [Point(seed.uniform(bounds[0],bounds[2]),seed.uniform(bounds[1],bounds[3])) for _ in range(min(180,12+int(area.area/40)))]
            for pt in pts:
                if placed>=min(5,1+int(parcel.area/1300)):break
                line=roads[int(streets.nearest(pt))];dist=line.project(pt);a=line.interpolate(max(0,dist-.2));b=line.interpolate(min(line.length,dist+.2))
                angle=math.atan2(b.y-a.y,b.x-a.x);bays=seed.choice([2,3,4]);lot=rect(pt.x,pt.y,bays*2.8+2,6.4,angle)
                if not free.covers(lot):continue
                s.layer='Block furnishings';outfit(s,pt.x,pt.y,angle,kind,color,bays,seed)
                if placed==0:focus=pt
                placed+=1;free=free.difference(lot.buffer(2.4))
        # Thin frontage strips cannot hold a whole stall. Fit a miniature
        # version or place a lit street medallion inside the actual free space.
        if not placed and not free.is_empty and free.area>.02:
            solid=max((g for g in getattr(free,'geoms',[free]) if g.geom_type=='Polygon'),key=lambda g:g.area,default=None)
            if solid is not None:
                circle=maximum_inscribed_circle(solid,tolerance=.12)
                u,v=circle.coords[0];r=min(1.85,circle.length*.79)
                if r>.10:
                    focus=Point(u,v);s.layer='Block furnishings';placed=1
                    s.pole(u,v,.06,.18,r,'#554b61',sides=10)
                    s.pole(u,v,.24,.08,r*.78,color,'Neon',sides=6+(i%5))
                    if r>.5:
                        h=min(3.2,1+r);s.pole(u,v,.32,h,r*.25,'#686173',sides=5)
                        s.pole(u,v,h+.32,r*.85,r*.53,color,'Hologram' if kind in ('screen','radio') else 'Neon',sides=4+(i%5),tip=r*.26)
        street_index=int(streets.nearest(focus));frontage=roads[street_index]
        projected=frontage.project(focus)
        start=max(0,min(frontage.length-11,projected-5.5))
        walk=[]
        for j in range(5):
            d=min(frontage.length,start+2.75*j)
            point=frontage.interpolate(d);before=frontage.interpolate(max(0,d-.2));after=frontage.interpolate(min(frontage.length,d+.2))
            direction=math.atan2(after.y-before.y,after.x-before.x)
            nx,nz=-math.sin(direction),math.cos(direction)
            side=1 if (focus.x-point.x)*nx+(focus.y-point.y)*nz>0 else -1
            cls=net['edges'][street_index]['kind']
            offset=side*{'arterial':6.05,'local':3.05,'collector':4.5,'east':4.8,'west':4.8,'foot':.55}[cls]
            walk.append([round(point.x+offset*nx,2),round(point.y+offset*nz,2)])
        blocks.append(dict(name=title,walk=walk,at=[round(focus.x,2),round(focus.y,2)],color=color,use=kind,sites=placed))
    return blocks
