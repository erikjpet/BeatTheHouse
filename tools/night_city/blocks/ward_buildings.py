"""Whole-lot buildings for the outer city, authored inside a 32 by 18 street parcel."""
import math

from shapely.geometry import Polygon

from city_mesh import Scene, rect


def pitched_roof(s, x, z, w, d, eave, rise, color):
    for side in (-1,1):
        edge = x+side*w/2
        s.face([(edge,eave,z-d/2),(edge,eave,z+d/2),(x,eave+rise,z+d/2),(x,eave+rise,z-d/2)],color)
        end = z+side*d/2
        s.face([(x-w/2,eave,end),(x+w/2,eave,end),(x,eave+rise,end)],color)


def courtyard(s, v):
    """Walk-up flats enclosing a garden, with open galleries on the court side."""
    brick = ('Ward brick','Cream brick','Wharf sash')[v]
    trim = ('#8ca6a0','#ab8575','#8194a8')[v]
    side = -1 if v==1 else 1
    rear = (14,18,10)[v]
    wing = (10,10,17)[v]
    s.box(0,.2,-5,28,rear,5,'#d8c6b1','#615b61',mat=brick)
    s.box(side*10.5,.2,2.1,7,wing,9,'#c7b5aa','#615b61',mat=brick)
    if v!=1:
        s.box(-side*11,.2,1,5.8,7+v*2,7.4,'#c6b7aa','#6a5b59',mat=brick)
    s.box(-side*2,.17,2.3,8,.26,5,'#658270',mat='Turf')
    for h in range(3,rear,3):
        s.box(0,h,-1.98,25,.28,1.5,trim)
        s.box(0,h+.8,-1.28,25,.13,.14,trim)
        for x in (-11,0,11):
            s.box(x,h,-1.3,.13,.85,.13,trim)
    for x,z in ((-2,2),(2,4)):
        s.pole(x,z,.35,1.5,.2,'#78685d',sides=5)
        s.pole(x,z,1.75,2,1.6,'#779472',sides=6,tip=.48)
    s.box(side*10.5,wing+.2,1,4.5,.8,4.8,'#6f7f80')
    if v==1:
        s.box(-8,rear+.2,-5.1,5,2.2,3,'#91b3ae',mat='Glass')
        pitched_roof(s,-8,-5.1,5.3,3.4,rear+2.4,1.2,'#88aaa4')


def cinema(s, v):
    """A low auditorium and a tall street marquee, with a diagonal corner entrance."""
    side = -1 if v==1 else 1
    col = ('#c46f83','#b38b60','#6fa6a9')[v]
    hall=Polygon([(-14,-7),(13,-7),(13,1),(8,6),(-14,6)])
    h=(9,12,8)[v]
    s.extrude(hall,.16,h,'#c8bab1','#535369','Deco')
    s.box(-4,h,-1,15,2.7,7,'#72677d')
    if v==2:
        s.pole(-6,-.5,h+2.7,2.3,3.0,col,sides=16,tip=1.15)
    s.box(side*9,.2,3,3.4,h+7.5,4,'#63556c')
    for k in range(3):
        s.box(side*9+(k-1)*.75,3.1,5.08,.28,h+3-k*.8,.22,col,mat='Neon')
    for level in (0,.52,1.04):
        s.box(-3,3.3+level,6,18.6-level, .31,3.1-level*.35,col,mat='Neon' if level==.52 else 'Paint')
    # Frame the portrait panel to match the atlas' physical display aspect.
    width=6.9
    from night_plan import PLAY_SCALE
    height=width*(420/256)*PLAY_SCALE*1.32/1.6
    x=-4; y=h-2
    s.box(x,y,2.6,width+.6,height+.45,.65,'#434559')
    u=v/3
    s.face([(x-width/2,y+height,3),(x+width/2,y+height,3),(x+width/2,y,3),(x-width/2,y,3)],
           '#ffffff','Sky media',[(u+.002,.002),(u+1/3-.002,.002),(u+1/3-.002,.498),(u+.002,.498)])


def parking_deck(s, v):
    steel=('#819a9d','#9b8496','#8a907e')[v]
    floors=(3,5,4)[v]
    for x in (-12,-3,6,12):
        for z in (-5,4):
            s.box(x,.15,z,.62,floors*2.8,.62,steel)
    for i in range(floors):
        y=1+i*2.8
        s.box(0,y,-.6,27,.42,11.5,'#737985','#596673')
        for z in (-6.2,5.05):
            s.box(0,y+.55,z,26.8,.31,.22,steel)
        # Alternating external ramps leave open slots through the street elevation.
        if i+1<floors:
            a,b=(-11,10) if i%2==0 else (10,-11)
            s.face([(a,y+.42,5.1),(a,y+.42,7.6),(b,y+3.22,7.6),(b,y+3.22,5.1)],'#999997')
            s.beam((a,y+1.3,7.6),(b,y+4.1,7.6),.14,steel)
    s.box(-12,.2,-4,3.5,floors*2.8+2.8,5,'#c2b9a8',mat='Pier stone')
    for x in (-6,1,8):
        for z in (-3,1):
            s.box(x,.95+(floors-1)*2.8+.48,z,1.7,.11,2.7,'#aebbb0')
    s.box(-12,floors*2.8+2,-1.42,3.05,.38,.18,'#71cfdf',mat='Neon')


def lantern_market(s, v):
    roofs=('#895d67','#517e81','#927357')
    for side in (-1,1):
        x=side*(8 if v!=2 else 9)
        h=4.4+(2.8 if side==1 and v==1 else 0)
        s.box(x,.17,-.45,8.6,h,13.2,'#d0beb0','#605961',mat='Laneway')
        pitched_roof(s,x,-.45,9.2,13.8,h+.17,1.9+(v==0),roofs[(v+side)%3])
        for j in range(4):
            z=-4.9+j*3.2
            s.box(x-side*4.35,2.45,z,1.6,.31,2.85,roofs[(v+j)%3])
    for z in (-4,1.4,6):
        s.beam((-7,5.3,z),(7,5.3,z),.12,'#ac9a83')
        for x in (-3,0,3):
            s.pole(x,z,4.35,.86,.47,'#eaa067' if x else '#e77982','Neon',sides=8)
    if v==2:
        s.box(0,4.4,-5,11,3.2,3.7,'#c3b8a4',mat='Laneway')


def silos(s, v):
    count=(3,2,4)[v]
    col=('#9e9e94','#82989d','#a78e7c')[v]
    for j in range(count):
        x=(j-(count-1)/2)*5.4-1
        h=(10,14,8)[v]+2*(j%2)
        s.pole(x,-2,.18,h,2.6,col,sides=12)
        s.pole(x,-2,h+.18,1.5,2.68,'#647481',sides=12,tip=.46)
        for y in (2.6,h-1.2):
            s.pole(x,-2,y,.27,2.68,'#626d74',sides=12)
    s.box(0,.2,4.1,26,3.6,5,'#c6b69f','#756961',mat='Cream brick')
    for x in (-9,2):
        s.box(x,.2,-2,.35,11+v,.35,'#728187')
    s.box(0,11+v,-2,23,.58,1.5,'#728187')
    s.box(11.3,.2,-2.1,4.5,16-v,5.3,'#c0b8aa',mat='Mill sash')
    s.box(11.3,15.7-v,-2.1,4.8,.35,5.6,'#c98267')


def bathhouse(s, v):
    tile=('#81a7a3','#a78b99','#799da9')[v]
    h=(5.2,7.5,6.4)[v]
    s.box(0,.15,-.7,26,h,13,'#d8c5b2','#717583',mat='Cream brick')
    x=(-7,5,0)[v]
    # Tiered round lantern and a slim boiler flue stand above the changing rooms.
    for y,r,top in ((h+.15,5.1,4.85),(h+2.6,4.3,3.1),(h+4.9,2.65,.65)):
        s.pole(x,-1,y,2.45,r,tile,sides=16,tip=top)
    s.pole(x,-1,h+2.45,.32,4.92,'#9ad9c5','Neon',sides=16)
    flue=11 if x<=0 else -11
    s.pole(flue,-4,h,7+v,.84,'#aa8278',sides=8,tip=.6)
    s.box(-3,2.9,6.1,12,.57,2.4,tile)
    for i in range(4):
        s.box(-7+i*2.65,1.6,6.88,2.32,1.38,.10,('#a65866','#517984')[v%2])


def boathall(s, v):
    col=('#688e94','#738597','#829483')[v]
    h=(4.5,7,5.6)[v]
    s.box(-2,.18,-1,23,h,12,'#b8c2bb',col,mat='Wharf sash')
    # Ribs span a barrel vault. Each roof panel has physical width and depth.
    for i in range(8):
        a,b=i*math.pi/8,(i+1)*math.pi/8
        def edge(t,z):
            return (-2+11.7*math.cos(t),h+.18+4.8*math.sin(t),z)
        s.face([edge(a,-7.2),edge(a,5.2),edge(b,5.2),edge(b,-7.2)],col if i%3 else '#9bb6b4')
        for z in (-7.2,-1,5.2):
            s.beam(edge(a,z),edge(b,z),.11,'#b2b8ab')
    for x in (9.8,13):
        s.box(x,.2,2.3,.32,8,.32,'#bc9770')
    s.box(11.4,8,1.6,4.4,.55,8.8,'#c8aa78')
    s.beam((11.5,8.1,5.6),(11.5,4.5,5.6),.1,'#848887')


def sky_inn(s, v):
    # Two unequal wings flank an open upper garden and a glazed lift shaft.
    crown=(25,32,38)[v]
    accent=('#699fae','#b97e8f','#86a997')[v]
    x=(-6,5,-5)[v]
    s.box(0,.17,-.3,27,5,13,'#c1c0ae','#737783',mat='Pier stone')
    wall=Polygon([(x-5,-6),(x+5,-6),(x+5,3.4),(x+3,5.4),(x-5,5.4)])
    s.extrude(wall,5.17,crown,'#c1cad3','#536272','Apartment lights',floor=2.45,bays_per_tile=12,floors_per_tile=16)
    other=-x
    s.extrude(rect(other,-1,7,9),5,5+crown*.48,'#acbdc0','#63717a','Office curtain',floor=2.45,bays_per_tile=12,floors_per_tile=16)
    s.box(0,crown*.54,-1.9,12,2.8,4,'#c5c6bd',mat='Broadcast glass')
    s.box(0,crown*.54+.2,.18,12,.24,.2,accent,mat='Neon')
    for level in range(9,crown-2,5):
        s.box(x+1,level,5.5,5.8,.45,1.4,'#91a09d')
    s.box(x-3,crown,-2.8,3,2.8,5,'#828f95')
    s.pole(other,-1,crown*.48+5,2.4,1.9,'#77947c',sides=7,tip=.5)


BUILDINGS={'sky inn':sky_inn,'court flats':courtyard,'picture house':cinema,'parking decks':parking_deck,
           'covered market':lantern_market,'grain elevator':silos,'public baths':bathhouse,
           'boat shed':boathall}

def building_model(kind, variant):
    scene=Scene()
    finish = {'grain elevator':'Ballast','boat shed':'Deck boards','covered market':'Setts',
              'court flats':'Setts','parking decks':'Asphalt'}.get(kind,'Concrete')
    scene.box(0,.012,0,32,.1,18,('#74818c','#748088','#938883')[variant],mat=finish)
    BUILDINGS[kind](scene,variant)
    return scene
