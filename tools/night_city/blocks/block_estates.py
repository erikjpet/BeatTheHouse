"""Named architecture and public space for each physical face of the street survey."""
import math
from shapely import STRtree, maximum_inscribed_circle
from shapely.geometry import LineString, Point
from shapely.ops import nearest_points, unary_union

from city_mesh import parts, rect
from night_architecture import Lot, BONE, IRON, INK
from night_plan import WIDTH, xy

# Historic survey coordinates identify a face independently of polygonization order.
# Its building form and street furniture describe what happens on that block.
BRIEFS = """
602 41 |Flywheel Shops|shed|wheel|faa458
221 98 |Orchard Observatory|villa|orrery|8ce3cf
821 93 |Breakwater Signals|lantern|semaphore|ffa56b
602 125|North Parcel Hall|arcade|gantry|e6ae75
763 127|Gull Net Loft|gable|rigging|69dbce
398 130|Sleeper Car Court|gallery|platform|83c9ee
73 137|Rain Barrel Gardens|villa|cistern|78d6b1
1067 158|Pearl Divers Club|rotunda|diving|ffa1ac
842 195|Pilot Needle|lantern|compass|8df1dd
602 203|Marquee Film Lab|terrace|spool|f497c3
751 232|Courier Switchboard|tower|semaphore|76dce9
1072 217|Sailmakers Square|arcade|rigging|eab489
216 235|Copper Kettle Court|villa|kiln|e4a689
75 243|Fern Aviary|gallery|trellis|91ca76
891 241|Customs Weighhouse|shed|balance|ecc278
396 277|Linotype Works|shed|spool|e9988b
1125 290|Ferry Light Steps|lantern|tide|83dfe5
214 290|Fiddlehead Mews|gable|harp|d4b16a
75 297|Wisteria Stairs|terrace|trellis|bb98df
598 300|Coil House|rotunda|coil|75ddd0
770 294|Broadcast Yard|tower|dish|eea1ab
848 327|Lantern Cloud Baths|rotunda|cistern|8dc6f0
213 340|School Bell Yard|gable|chime|efb963
649 338|Blue Note Steps|gallery|harp|77bcf2
679 376|Crown Pip|lantern|wheel|f6c259
520 386|Mint Wedge|terrace|balance|65e1ba
799 393|Peacock Walk|arcade|fan|bf9be5
571 399|Ribbon Court|gallery|spool|e78fb6
387 404|Gramophone Alley|rotunda|horn|f5aa69
215 405|Carpenters Court|gable|trellis|e4ab86
653 402|Token Press|shed|coin|eacd87
1063 418|Palace Palm Court|terrace|fan|f5c86a
492 412|Pendulum Island|tower|chime|72dbd4
521 443|Croupier Steps|arcade|coin|e99d8c
326 468|Domino Laundry|gallery|rigging|9acbb9
809 459|Velour Gardens|villa|fan|ce90ba
594 462|Opal Picture Hall|arcade|spool|ad96e8
415 473|Comet Bowling Green|terrace|orrery|95d7cd
220 479|Orchard Pump Court|gable|cistern|a0d89c
76 503|West Ward Kilnhouses|villa|chime|eb9a79
479 484|Penny Counter|rotunda|coin|d8b071
286 515|Switch Key|shed|semaphore|e39b5f
248 530|Match Striker|lantern|kiln|e69780
325 555|Tailors Arcade|arcade|trellis|e0a2a4
815 551|Glassblower Steps|terrace|kiln|75d9c6
182 559|West Valve House|tower|wheel|92c1b5
595 555|Copper Wire Exchange|shed|coil|d79270
424 554|Boilermakers Hall|gable|balance|ef996e
250 564|Sparrow Courtyard|villa|rigging|b6c989
211 636|Riveters End|gallery|gantry|e3a56e
599 652|Cullet Works|shed|kiln|8ad0c7
115 651|Dahlia Water Garden|rotunda|trellis|d99c8c
400 669|Sisters Assembly Yard|tower|gantry|ec9c69
848 659|Tidal Instrument Yard|lantern|diving|78d3e1
256 703|Reed Organ Walk|gallery|chime|cda875
88 728|Alder Seed Exchange|gallery|cistern|9bce86
600 744|Scorekeepers Terrace|terrace|platform|a6d487
393 748|Crucible Wharf|tower|kiln|f0a170
"""

def feature(lot, motif, r):
    """Equipment, sculpture or landscape, scaled to a clear circular pad."""
    L=lot;p=L.p;q=L.q
    def beam(a,b,w,c,mat='Paint'):L.tube(tuple(k*r for k in a),tuple(k*r for k in b),w*r,c,mat)
    def box(x,y,z,w,h,d,c,mat='Paint'):L.box(x*r,y*r,z*r,w*r,h*r,d*r,c,mat)
    def drum(x,y,z,rad,h,c,mat='Paint',n=12,tip=None):L.drum(x*r,y*r,z*r,rad*r,h*r,c,mat,n,None if tip is None else tip*r)
    def ring(x,y,z,rad,c,axis='z'):L.ring(x*r,y*r,z*r,rad*r,c,width=.055*r,axis=axis,n=20)
    if motif in ('wheel','spool','coin','orrery'):
        for side in (-1,1):
            beam((side*.55,0,0),(0,.85,0),.075,IRON)
        if motif=='coin':
            L.move('mint inspection drum',(0,.9*r,0),(0,1,0),lambda t:((0,0,0),math.tau*t/12))
        elif motif in ('wheel','spool','orrery'):
            L.move('axle',(0,.9*r,0),(0,0,1),lambda t:((0,0,0),math.tau*t/12))
        ring(0,.9,0,.65,p)
        if motif=='orrery':
            ring(0,.9,0,.51,q,'x');drum(0,.73,0,.22,.34,p,'Hologram')
        elif motif=='spool':
            ring(0,.9,-.44,.65,q);beam((0,.9,-.5),(0,.9,.1),.23,IRON)
            for j in range(5):
                a=j*math.tau/5;beam((.45*math.cos(a),.9+.45*math.sin(a),-.44),(.45*math.cos(a),.9+.45*math.sin(a),0),.08,p)
        elif motif=='coin':
            for j in range(3):beam((-.28+.17*j,.65,.03),(-.05+.17*j,1.13,.03),.068,q,'Neon')
        else:
            for j in range(8):
                a=j*math.tau/8;beam((0,.9,0),(.64*math.cos(a),.9+.64*math.sin(a),0),.04,q)
        L.static()
    elif motif in ('rigging','trellis','platform','gantry'):
        for u in (-.65,.65):
            for v in (-.32,.32):beam((u,0,v),(u,1,v),.06,IRON)
        if motif=='trellis':
            for j in range(6):box(-.65+.26*j,1,0,.12,.14,1,p)
            for j in (-.6,0,.6):L.tree(j*r,.23*r,.72*r)
        elif motif=='rigging':
            for j in range(7):
                x=-.62+j*.2;h=.8+.3*abs(x)
                beam((x,h,-.32),(x+.18,h,.32),.03,q)
                box(x,h-.22,0,.14,.26,.28,p if j%2 else q)
        elif motif=='platform':
            box(0,.1,0,1.6,.23,.9,'#a79b87');box(0,1,0,1.6,.13,1,p)
            for u in (-.47,.47):box(u,.35,.05,.44,.12,.35,q)
            L.move('platform baggage cart',(0,.35*r,-.22*r),(0,1,0),lambda t:((.49*r*math.sin(t*math.tau/12),0,0),0))
            box(0,.34,-.22,.30,.12,.18,'#b8956f');box(.04,.46,-.22,.18,.12,.15,p)
            L.static()
        else:
            beam((-.8,1.08,0),(.84,1.08,0),.105,p);beam((.32,1.03,0),(.32,.46,0),.035,q)
            box(.32,.27,0,.44,.25,.4,'#ae7455')
    elif motif in ('kiln','cistern','diving','coil'):
        if motif=='kiln':
            drum(0,.08,0,.61,.64,'#af7157',n=10,tip=.5)
            drum(0,.72,0,.5,.4,'#8a6262',tip=.27);drum(0,1.12,0,.27,.57,IRON)
            ring(0,.29,0,.60,p,'y')
            L.move('furnace draft',(0,1.69*r,0),(0,1,0),lambda t:((0,.20*r*(1+math.sin(t*math.tau/4)),0),t*math.tau/12))
            for j in range(3):beam((-.11+.07*j,1.70+j*.12,0),(.03+.07*j,1.82+j*.12,.05),.034,'#e9b489','Hologram')
            L.static()
        elif motif=='cistern':
            for u,v in ((-.4,-.25),(.4,-.25),(0,.43)):beam((u,0,v),(u,.76,v),.065,IRON)
            drum(0,.67,0,.55,.65,'#709496');drum(0,1.32,0,.6,.27,q,tip=.08)
            ring(0,.8,0,.55,p,'y')
            L.move('pump flywheel',(.35*r,.38*r,.28*r),(0,0,1),lambda t:((0,0,0),math.tau*t/6))
            ring(.35,.38,.28,.23,q)
            for j in range(4):
                a=j*math.pi/2;beam((.35,.38,.28),(.35+.21*math.cos(a),.38+.21*math.sin(a),.28),.035,p)
            L.static()
        elif motif=='diving':
            drum(0,.15,0,.64,.73,'#bda079',n=12,tip=.55)
            drum(0,.88,0,.55,.37,'#c3a37e',tip=.17);ring(0,.64,.54,.27,p)
            for u in (-.52,.52):drum(u,.37,0,.16,.38,IRON)
        else:
            drum(0,.1,0,.24,1.68,IRON)
            for j in range(4):ring(0,.36+j*.31,0,.62-.07*j,p if j%2 else q,'y')
    elif motif in ('horn','dish','fan','harp','balance'):
        beam((0,0,0),(0,.86,0),.095,IRON)
        if motif in ('horn','dish'):
            a=L.p3(0,.74*r,0);b=L.p3(.36*r,1.17*r,.32*r)
            L.s.beam(a,b,.1*r,q,sides=16,tip=(.6 if motif=='dish' else .4)*r)
            if motif=='dish':beam((.36,1.17,.32),(.60,1.46,.54),.035,p,'Neon')
            else:ring(-.24,.6,0,.31,p)
        elif motif=='balance':
            beam((-.72,.97,0),(.72,.97,0),.08,q)
            for u in (-.57,.57):beam((u,.94,0),(u,.45,0),.025,IRON);drum(u,.41,0,.23,.07,p)
        else:
            for j in range(7):
                x=(j-3)*.2;h=1.4-abs(x)*.7 if motif=='fan' else 1.2+x*.62
                beam((x*.13 if motif=='fan' else x,.2,0),(x,h,0),.045,p if j%2 else q,'Neon')
            if motif=='harp':beam((-.62,.8,0),(.62,1.61,0),.08,q)
    else:
        beam((0,0,0),(0,1.6,0),.065,IRON)
        if motif=='semaphore':
            for y,s in ((1.42,1),(.9,-1)):
                beam((0,y,0),(.56*s,y+.24,0),.10,p);drum(.55*s,y+.23,0,.12,.12,q,'Neon')
        elif motif=='tide':
            for j in range(7):box(.13,.2+j*.21,0,.32 if j%2 else .50,.07,.12,p)
        elif motif=='compass':
            ring(0,.5,0,.66,p,'y');beam((-.5,.51,-.4),(.51,.54,.4),.065,q)
        else:
            beam((-.72,1.6,0),(.72,1.6,0),.07,q)
            for j in range(5):
                x=(j-2)*.25;beam((x,1.6,0),(x,.57+j*.13,0),.065,p)

def design_blocks(s,data,net):
    faces=[g for g,_ in data['blocks']];lookup=STRtree(faces)
    roads=[LineString(e['p']).buffer(WIDTH[e['kind']]+1) for e in net['edges']]
    obstacles=unary_union(roads+data['reservations']+[data['rail'][0][0].buffer(4)]+
                          [g for g,_,kind in data['water_landscape'] if kind in ('sand','water')])
    curb_network=unary_union(roads)
    occupied=unary_union(data['reservations']+[g for g,*_ in s.footprints]+[data['rail'][0][0].buffer(3.6)])
    estates={};net['districts']=[]
    for line in BRIEFS.strip().splitlines():
        coord,name,form,motif,color=[value.strip() for value in line.split('|')]
        anchor=Point(xy(tuple(map(float,coord.split()))))
        idx=int(lookup.nearest(anchor));face=faces[idx]
        if idx in estates or face.distance(anchor)>.65:raise ValueError('Ambiguous block for '+name)
        open_space=max(parts(face.difference(obstacles)),key=lambda g:g.area,default=None)
        inlay=True;radius=0
        if open_space is not None:
            circle=maximum_inscribed_circle(open_space,tolerance=.2)
            center=Point(circle.coords[0]);radius=min(7.8,circle.length*.67);inlay=radius<2.25
        if inlay:
            island=max(parts(face.difference(occupied)),key=lambda g:g.area,default=None)
            if island is None:raise ValueError('No pavement for '+name)
            circle=maximum_inscribed_circle(island,tolerance=.05)
            center=Point(circle.coords[0]);radius=min(2.1,circle.length*.72)
        x,z=center.coords[0];p='#'+color;L=Lot(s,x,z,p,'#e6c994',name)
        pad=center.buffer(radius*1.08,quad_segs=8)
        if inlay:
            # Small traffic gores get flush enamel inlays clear of vehicle height.
            L.drum(0,.006,0,radius,.026,'#596170',n=12)
            crests={
                'wheel':[(-.72,-.3),(-.43,.42),(0,.10),(.42,.42),(.72,-.3),(-.72,-.3)],
                'balance':[(-.7,.05),(0,-.5),(.7,.05),(0,.5),(-.7,.05)],
                'chime':[(-.58,-.55),(.55,-.55),(0,-.49),(.32,.5),(.03,.64),(-.13,.47),(.32,.5)],
                'coin':[(-.58,-.5),(.55,-.5),(.55,.52),(-.58,.52),(-.58,-.5),(.55,.52)],
                'semaphore':[(-.6,.47),(.25,-.40),(.50,-.15),(.70,-.34),(.33,-.67),(-.6,.3)],
                'kiln':[(-.53,.5),(-.07,-.2),(.18,-.65),(.55,-.35),(.25,.01),(-.39,.63)],
            }
            if motif in crests:path=crests[motif]
            else:
                count=5+len(name)%5
                path=[((.75 if j%2 else .34)*math.cos(j*math.pi/count),
                       (.75 if j%2 else .34)*math.sin(j*math.pi/count)) for j in range(2*count+1)]
            for a,b in zip(path,path[1:]):
                L.tube((radius*a[0],.044,radius*a[1]),(radius*b[0],.044,radius*b[1]),min(.09,radius*.08),p)
        else:
            entry=nearest_points(center,curb_network)[1]
            axis=math.atan2(entry.y-z,entry.x-x);r=radius
            gardens=motif in ('harp','trellis','orrery','chime','fan')
            workshops=motif in ('kiln','spool','coil','gantry','semaphore','balance')
            marine=motif in ('rigging','diving','tide','cistern')
            # Landscaped precincts use the shape of the available ground.
            # Piers run across their slats, workshops open onto loading aprons.
            if gardens:
                pad=rect(x,z,2.45*r,1.72*r,axis).buffer(.16*r,quad_segs=3).intersection(open_space)
                s.slab(pad,.075,'#486651','Turf')
                hard=LineString([(x-.92*r*math.cos(axis),z-.92*r*math.sin(axis)),entry]).buffer(.80)
                s.slab(hard.intersection(pad),.085,'#948778','Ballast')
            elif workshops:
                pad=rect(x,z,2.2*r,1.68*r,axis).intersection(open_space)
                s.slab(pad,.08,'#5d5d67','Concrete')
            elif marine:
                pad=rect(x,z,2.42*r,1.38*r,axis).intersection(open_space)
                s.slab(pad,.08,'#806957','Deck boards')
            else:
                pad=rect(x,z,1.98*r,1.58*r,axis).buffer(.18*r,quad_segs=1).intersection(open_space)
                s.slab(pad,.08,'#736477','Setts')
            def at(u,v):
                return (x+r*(math.cos(axis)*u-math.sin(axis)*v),
                        z+r*(math.sin(axis)*u+math.cos(axis)*v))
            if gardens:
                for u,v in ((-.89,.63),(-.59,.7),(.75,-.56)):
                    xx,zz=at(u,v)
                    if pad.covers(Point(xx,zz).buffer(.17*r)):
                        L.tree(xx-x,zz-z,.43*r)
            elif workshops or marine:
                for j in range(-5,6):
                    u=j*.2
                    a=at(u,-.61);b=at(u,.61 if marine else -.43)
                    if pad.covers(LineString([a,b])):
                        s.beam((a[0],.12,a[1]),(b[0],.12,b[1]),.08,'#af987d' if marine else '#cab17b')
            else:
                for side in (-1,1):
                    xx,zz=at(-.68,.63*side)
                    s.box(xx,.18,zz,.48*r,.42,.6,'#b19180',angle=axis)
            feature(L,motif,r*.78)
            # Build a public entrance through the unoccupied part of the block.
            approach=LineString([center,entry]).buffer(.81).intersection(open_space).difference(pad)
            s.slab(approach,.055,'#8b837d' if gardens else '#74717a','Ballast' if gardens else 'Concrete')
            data['reservations'].extend([pad.buffer(2),approach.buffer(.45)])
        record=dict(name=name,form=form,motif=motif,color=p,at=[x,z],inlay=inlay)
        estates[idx]=record;net['districts'].append(record)
    if len(estates)!=len(faces) or len({(b['form'],b['motif']) for b in estates.values()})!=len(faces):
        raise ValueError('Each street block must have a distinct architectural brief')
    data['district_tree']=lookup;data['districts']=estates
