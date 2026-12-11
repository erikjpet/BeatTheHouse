"""Build the upper city on surveyed parcels with room for a real podium."""
import math
import random

from PIL import Image, ImageDraw
from shapely import prepare
from shapely.affinity import scale
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

from city_mesh import rect
from city_surfaces import font
from night_plan import WIDTH

# Each metropolitan center has its own skyline and tapers into its neighbors.
CENTERS=(('center',150,112),('radio',92,85),('theatre',96,82),
         ('turntable',86,75),('terraces',68,77),('glass',70,65))
FORMS=('lantern','split','spire','steps','oval','blade','frame')
ACCENTS=('#70e4f2','#e465a1','#9598ff','#ffc36d','#57d3c6','#b481ef')
GLASS=('Office curtain','Apartment lights','Broadcast glass')
WORDS=('NIGHT WAVE','SILVER RIBBON','AFTER HOURS','QUEEN LINE','LAST INNING','LUCKY DRAW')

def glass_image(i):
    rng=random.Random(920+i);im=Image.new('RGB',(256,256),('#172b40','#302e40','#162638')[i]);d=ImageDraw.Draw(im)
    for y in range(16):
        suite=rng.random()
        for x in range(12):
            lit=rng.random() < (.68 if suite>.34 else .2)
            palette=(('#7aafbd','#acd7cf','#d5cc9f'),('#f3c793','#d18e81','#9cb9be'),('#8babc7','#6e87bd','#aacabf'))[i]
            color=rng.choice(palette) if lit else rng.choice(('#293d52','#33495b','#26374b'))
            a=x*256//12;b=(x+1)*256//12
            d.rectangle((a+2,y*16+3,b-3,y*16+11),fill=color)
            if i==1 and x%2==0:d.line((a,y*16+12,b,y*16+12),fill='#74717b')
    return im

def media_image():
    # Original illuminated posters. The artwork reads at distance without labels.
    w,h=256,420;out=Image.new('RGB',(w*3,h*2))
    for i,word in enumerate(WORDS):
        accent=ACCENTS[(i+1)%6];bg=('#212f5a','#40224c','#223e58','#124853','#2a325a','#5c3050')[i]
        im=Image.new('RGB',(w,h),bg);d=ImageDraw.Draw(im)
        for y in range(12,330,22):d.line((0,y,256,y-45),fill='#516180',width=3)
        if i==0: # An angular stage mask with a single signal-red eye.
            d.ellipse((20,40,240,270),fill='#d25391')
            d.polygon([(45,103),(105,68),(182,78),(218,134),(198,204),(145,265),(95,231),(64,170)],fill='#e7dfb5')
            d.polygon([(46,102),(110,61),(177,74),(205,117),(143,103),(97,144),(63,166)],fill='#514985')
            d.polygon([(86,159),(134,140),(125,166)],fill='#283450');d.polygon([(143,143),(202,129),(167,166)],fill='#222d46')
            d.ellipse((168,141,181,154),fill='#ff497d');d.line([(138,154),(127,195),(147,195)],fill='#68899b',width=6)
            d.line([(116,216),(147,219),(164,205)],fill='#ad5276',width=6)
        elif i==1:
            for k in range(6):
                d.arc((-110+k*12,38+k*14,280-k*6,289+k*9),195,500,fill=accent if k%2 else '#f0d4da',width=9)
        elif i==2:
            d.ellipse((26,47,225,244),fill='#dfa27f');d.ellipse((92,33,243,210),fill=bg)
            for k in range(4):d.arc((30+k*17,163+k*10,227-k*7,317-k*6),8,156,fill='#79d8db',width=5)
        elif i==3:
            d.ellipse((51,40,211,200),outline=accent,width=14)
            d.polygon([(20,192),(225,176),(187,232),(63,244)],fill='#f1c185')
            for k in range(3):d.arc((5,184+k*26,260,265+k*26),10,168,fill='#74ebe0',width=6)
        elif i==4:
            d.polygon([(128,48),(236,151),(128,265),(16,151)],outline=accent,width=12)
            d.ellipse((79,102,180,203),fill='#ffdaaa');d.arc((29,96,135,207),286,68,fill='#ad4c72',width=5)
        else:
            for k in range(3):
                x=24+k*39;y=116-k*29
                d.rounded_rectangle((x,y,x+95,y+146),radius=9,fill=['#8075ba','#519eaa','#ecc18f'][k],outline='#ebe0bd',width=5)
            d.polygon([(168,103),(192,132),(168,161),(145,132)],fill='#bf4776')
        d.rectangle((0,296,w,420),fill='#17273a')
        for j,line in enumerate(word.split()):d.text((12,300+48*j),line,font=font(41,True),fill='#ffdfac' if j else accent)
        out.paste(im,((i%3)*w,(i//3)*h))
    return out

def zoning(net,x,z):
    peaks=[]
    for key,reach,height in CENTERS:
        a,b=net['camera'][key]
        peaks.append(height*math.exp(-((x-a)**2+(z-b)**2)/(reach*reach)))
    return max(peaks)

def build_skyline(s,net,data,roads,legal,passages):
    rng=random.Random(21851)
    setbacks=unary_union([ln.buffer(WIDTH[kind]+3.28) for ln,_,kind in roads])
    land=legal.difference(setbacks);prepare(land)
    candidates=[]
    for ln,name,kind in roads:
        if kind=='foot':continue
        for t in range(8,int(ln.length)-6,7):
            a,b=ln.interpolate(t-2),ln.interpolate(t+2);mid=ln.interpolate(t)
            angle=math.atan2(b.y-a.y,b.x-a.x)
            for side in (-1,1):
                for w,d in ((51,34),(43,30),(36,27),(31,22),(26,19),(21,16),(16,13)):
                    offset=(WIDTH[kind]+3.65+d/2)*side
                    x=mid.x-math.sin(angle)*offset;z=mid.y+math.cos(angle)*offset
                    h=zoning(net,x,z)
                    if h<16:continue
                    site=rect(x,z,w,d,angle)
                    if land.covers(site) and site.intersection(passages).area < site.area*.18:
                        candidates.append((h*.75+w*1.58+rng.uniform(-20,20),x,z,w,d,angle,h,name,site,side));break
    candidates.sort(reverse=True,key=lambda c:c[0]);chosen=[];sites=[]
    by_district={}
    for _,x,z,w,d,angle,peak,street,site,side in candidates:
        # Several distinct centers, with room for lower skyline and civic views.
        idx=int(data['district_tree'].nearest(Point(x,z)))
        quota=5 if peak>61 else 2
        if by_district.get(idx,0)>=quota:continue
        if any(site.distance(other)<(9 if peak>60 else 14) for other in sites):continue
        block=data['districts'][idx]['name'];i=len(chosen);seed=rng.randrange(100000)
        rng2=random.Random(seed);h=min(peak*rng2.uniform(.77,1.55)+12,min(w,d)*rng2.uniform(3.1,5.15))
        form=FORMS[(i+int(peak)//14)%len(FORMS)]
        if w>=36 and peak>55:
            form=('gate','signal','theatre')[i%3];h=min(171,max(h,peak*1.34))
        signature=None
        if by_district.get(idx,0)==0 and w>=30:
            signature={'Broadcast Yard':('Relay Gate','gate',147),
                       'Copper Wire Exchange':('Night Wave House','signal',141),
                       'Palace Palm Court':('Crescent Picture Palace','theatre',115),
                       'Linotype Works':('Night Edition','lantern',96)}.get(block)
            if signature:_,form,h=signature
        entry=draw_tower(s,x,z,w,d,angle,side,h,form,i,seed,passages)
        entry.update(block=block,street=street,at=[x,z],width=w,depth=d,angle=angle)
        if signature:entry['name']=signature[0]
        chosen.append(entry);sites.append(site);by_district[idx]=by_district.get(idx,0)+1
        s.footprints.append((site.difference(passages),block,'core'))
        if len(sites)>=59:break
    net['skyline']=chosen
    return sites

def draw_tower(s,x,z,w,d,angle,side,H,form,i,seed,passages):
    rng=random.Random(seed);co,si=math.cos(angle),math.sin(angle);side=-side
    c=ACCENTS[(i+int(H))%len(ACCENTS)];trim='#899bab';steel='#344854';glass=GLASS[i%3]
    s.layer=f'Tower {seed}'
    # Convert portrait pixels to physical metres before the non-uniform survey transform.
    from night_plan import PLAY_SCALE
    MEDIA_HEIGHT_PER_WIDTH=(420/256)*PLAY_SCALE*1.32/1.6
    def pt(u,y,v):return (x+co*u-si*v,y,z+si*u+co*v)
    def outline(W,D,cut=.13,u=0,v=0):
        A=W*.5;B=D*.5;k=min(W,D)*cut
        return Polygon([(pt(u+a,0,v+b)[0],pt(u+a,0,v+b)[2]) for a,b in
           [(-A+k,-B),(A-k,-B),(A,-B+k),(A,B-k),(A-k,B),(-A+k,B),(-A,B-k),(-A,-B+k)]])
    def box(u,y,v,W,h,D,color,mat='Paint'):s.box(*pt(u,y,v),W,h,D,color,angle=angle,mat=mat)
    def beam(a,b,r,color,mat='Paint'):s.beam(pt(*a),pt(*b),r,color,mat)
    def shell(poly,lo,hi,mat=glass,cap=steel):s.extrude(poly,lo,hi,'#e3e6e7',cap,mat,2.12,i*.17,12,16)
    def lip(poly,y,color=c,thick=.4):
        p=scale(poly,1.012,1.012,origin='centroid');s.extrude(p,y,y+thick,color,color,'Neon')
    base=rng.uniform(6.4,11.4);pod=outline(w,d,.07)
    shell(pod.difference(passages),.1,base,'Broadcast glass')
    shell(pod,base,base+1.1,'Broadcast glass');lip(pod,base+.45,c,.26)
    for j in range(3):
        u=(j-1)*w*.29
        if rect(*pt(u,0,side*d*.47)[::2],w*.26,d*.10,angle).intersects(passages):continue
        box(u,3.2,side*(d*.47),w*.255,.68,d*.055,'#977f80')
        box(u,3.72,side*(d*.482),w*.23,.19,d*.042,c,'Neon')
    W=w*.87;D=d*.82;body=outline(W,D);roof=H
    if form in ('split','gate'):
        shell(body,base,H*.27)
        for k in (-1,1):
            col=outline(W*(.35 if form=='gate' else .43),D,.08,k*W*(.317 if form=='gate' else .265));top=H*(.83 if k<0 and form=='split' else 1)
            shell(col,H*.27,top);lip(col,top-.7)
        for y in ((.60,) if form=='gate' else (.57,.76)):
            bridge=W*(.40 if form=='gate' else .29)
            box(0,H*y,0,bridge,3.1,D*.48,trim,glass);box(0,H*y+.14,side*D*.237,bridge,.31,.28,c,'Neon')
        if form=='gate':
            shell(outline(W*.97,D*.70),H*.87,H*1.015);lip(outline(W*.97,D*.70),H*1.015,c,.65);roof=H*1.015+1
            for k in (-1,1):beam((k*W*.32,base,side*D*.51),(k*W*.32,H*.86,side*D*.51),.56,c,'Neon')
    elif form=='signal':
        shell(body,base,H*.78)
        cap=outline(W*.80,D*.84,.12,-W*.06);shell(cap,H*.78,H);lip(cap,H-.9)
        for k in (-.39,-.25,.18,.26,.37):beam((W*k,base,side*D*.51),(W*k,H*.775,side*D*.51),.44,c,'Neon')
        box(W*.18,H,0,W*.13,7,D*.50,steel);roof=H+7
    elif form=='theatre':
        shell(body,base,H*.54)
        for bottom,top,frac in ((.54,.72,.88),(.72,.86,.70),(.86,1,.55)):
            crown=outline(W*frac,D*frac,.24);shell(crown,H*bottom,H*top);lip(crown,H*top-.56,c,.75)
        for k in (-.37,.37):beam((W*k,base,side*D*.5),(W*k,H*.53,side*D*.5),.46,'#f18ea7','Neon')
    elif form in ('steps','spire','blade'):
        levels={'steps':(.35,.59,.8,1),'spire':(.52,.76,.91,1),'blade':(.67,.84,1)}[form];lo=base
        for j,v in enumerate(levels):
            width=W*(1-j*(.135 if form=='steps' else .17));dep=D*(1-j*.11)
            shift=j*W*(.055 if form!='spire' else 0)
            seg=outline(width,dep,.13 if form!='blade' else .28,shift)
            shell(seg,lo,H*v);lip(seg,H*v-.55,c if j%2==0 else trim,.36);lo=H*v
        if form=='spire':
            roof=H+12;s.pole(x,z,H,12,.56,trim,sides=6,tip=.12);s.pole(x,z,roof-.6,.6,.24,'#ff5963','Neon',sides=6)
    elif form=='oval':
        ring=Polygon([(pt(W*.49*math.cos(t*math.tau/24),0,D*.49*math.sin(t*math.tau/24))[0],
                       pt(W*.49*math.cos(t*math.tau/24),0,D*.49*math.sin(t*math.tau/24))[2]) for t in range(24)])
        shell(ring,base,H)
        for y in (.37,.62,.86,.98):lip(ring,H*y,c,.6)
        cap=scale(ring,.74,.74,origin='centroid');shell(cap,H,H+4);lip(cap,H+4,c,.4);roof=H+4.4
    else:
        shell(body,base,H)
        for k in (-1,1):
            beam((k*W*.40,base,side*D*.50),(k*W*.40,H,side*D*.50),.30,c,'Neon')
        if form=='frame':
            for j in range(3):
                beam(((-1)**j*W*.36,base+(H-base)*j/3,side*D*.50),((-1)**(j+1)*W*.36,base+(H-base)*(j+1)/3,side*D*.50),.42,'#9daec6')
            for k in (-1,1):box(k*W*.39,H,0,W*.06,5,D*.84,trim)
            box(0,H+4.5,0,W*.82,.70,D*.86,steel);roof=H+5.2
        else:
            for k in (-1,0,1):box(k*W*.15,H*.75,0,W*.09,H*.27,D*.92,steel)
            lip(body,H-.6)
    if form in ('lantern','frame','blade','signal','theatre','gate') or (form=='split' and i%2==0):
        tile={'signal':0,'theatre':2,'gate':1}.get(form,i%6);U=tile%3/3;V=tile//3/2
        sw=W*(.33 if form=='split' else .63);sh=sw*MEDIA_HEIGHT_PER_WIDTH
        u=W*.265 if form=='split' else 0;y=max(base+1,H*.55-sh*.5)
        if form in ('gate','signal','theatre'):
            sw=W*(.28 if form=='gate' else .71);u=W*.317 if form=='gate' else 0
            sh=min(H*.53,sw*MEDIA_HEIGHT_PER_WIDTH);sw=sh/MEDIA_HEIGHT_PER_WIDTH;y=base+2
        for direction in (-1,1):
            v=direction*(D*.50+.48);a=u-sw*.5*direction;b=u+sw*.5*direction
            box(u,y-.22,v-direction*.17,sw+.44,sh+.44,.26,'#334454')
            s.face([pt(a,y+sh,v),pt(b,y+sh,v),pt(b,y,v),pt(a,y,v)],'#ffffff','Sky media',
                   [(U+.002,V+.002),(U+1/3-.002,V+.002),(U+1/3-.002,V+.5-.002),(U+.002,V+.5-.002)])
    if form in ('signal','theatre'):
        # An avenue-facing return screen continues the marquee around the
        # corner. On a north–south street this is the elevation seen on approach.
        tile=0 if form=='signal' else 4
        u0=(tile%3)/3;v0=(tile//3)/2
        sw=D*.66;lo=H*(.20 if form=='signal' else .13);hi=H*(.76 if form=='signal' else .51)
        for k in (-1,1):
            u=k*(W*.5+.28)
            box(u,lo-.36,0,.42,hi-lo+.72,sw+.75,'#324259')
            face_u=u+k*.24
            # Narrow elevations stack independently framed LED modules.
            count=max(1,round((hi-lo)/(sw*MEDIA_HEIGHT_PER_WIDTH)))
            slot=(hi-lo)/count
            height=min(sw*MEDIA_HEIGHT_PER_WIDTH,slot*.94)
            screen_w=height/MEDIA_HEIGHT_PER_WIDTH
            for row in range(count):
                bottom=lo+row*slot+(slot-height)*.5
                top=bottom+height
                art=(tile+row*2)%6;u0=art%3/3;v0=art//3/2
                s.face([pt(face_u,top,k*screen_w/2),pt(face_u,top,-k*screen_w/2),pt(face_u,bottom,-k*screen_w/2),pt(face_u,bottom,k*screen_w/2)],
                   '#ffffff','Sky media',[(u0+.002,v0+.002),(u0+1/3-.002,v0+.002),(u0+1/3-.002,v0+.5-.002),(u0+.002,v0+.5-.002)])
            for edge in (-1,1):beam((u,lo,edge*(sw*.5+.45)),(u,hi,edge*(sw*.5+.45)),.20,c,'Neon')
        if form=='signal':
            for level in (.81,.88,.95):
                box(-W*.06,H*level,0,W*.81,.42,D*.85,'#62cae5','Neon')
    if form in ('steps','spire','blade','oval') and i%2==0:
        s.moving('Roof beacon '+str(i),(x,roof,z),(0,1,0),lambda t:((0,0,0),t*math.tau/8))
        s.beam((x,roof+.34,z),(x+min(3,w*.13),roof+.34,z),.15,c,'Neon')
    s.layer=f'Tower {seed}'
    return dict(form=form,height=round(roof+.6,2))
