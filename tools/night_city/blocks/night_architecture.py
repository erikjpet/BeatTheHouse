"""Model the working pieces and architecture of each named block in the night city."""
import math
import random
from city_mesh import rect
from city_surfaces import SIGNS
from city_details import crane

TAU=2*math.pi
INK='#182039';IRON='#394558';COPPER='#be7654';BONE='#fce3b1';GLASS='#267382'
def wave(t,period=6):return math.sin(TAU*t/period)

class Lot:
    def __init__(self,s,x,z,primary,secondary,name):
        self.s=s;self.x=x;self.z=z;self.p=primary;self.q=secondary;self.name=name
        self.static()
    def static(self):self.s.layer=self.name
    def p3(self,u,h,v):return (self.x+u,h,self.z+v)
    def box(self,u,h,v,w,dh,d,color,mat='Paint',angle=0):
        self.s.box(self.x+u,h,self.z+v,w,dh,d,color,angle=angle,mat=mat)
    def tube(self,a,b,r,color,mat='Paint',sides=5):
        self.s.beam(self.p3(*a),self.p3(*b),r,color,mat,sides)
    def drum(self,u,h,v,r,ht,c,mat='Paint',n=16,tip=None):
        self.s.pole(self.x+u,self.z+v,h,ht,r,c,mat,n,tip)
    def ring(self,u,h,v,r,c,mat='Neon',width=.28,axis='y',n=24):
        def pt(a):
            x=r*math.cos(a);y=r*math.sin(a)
            return (u+x,h,v+y) if axis=='y' else (u+x,h+y,v) if axis=='z' else (u,h+y,v+x)
        for i in range(n):self.tube(pt(i*TAU/n),pt((i+1)*TAU/n),width,c,mat)
    def shell(self,u,v,w,d,h,material='Brick',wall='#d3af93',roof='#404755',base=0):
        shape=rect(self.x+u,self.z+v,w,d)
        if base==0:self.s.footprints.append((shape,self.name,'building'))
        self.s.extrude(shape,base,base+h,wall,roof,material,2.65)
        self.box(u,base+h-.32,v,w+.48,.48,d+.48,roof)
        self.box(u,base+.15,v,w+.35,.44,d+.35,'#525464')
    def gable(self,u,v,w,d,base,rise,col):
        for side in [-1,1]:
            self.s.face([self.p3(u-w/2,base,v+side*d/2),self.p3(u+w/2,base,v+side*d/2),self.p3(u+w/2,base+rise,v),self.p3(u-w/2,base+rise,v)],col,n=(0,.86,side*.5))
        for side in [-1,1]:
            self.s.face([self.p3(u+side*w/2,base,v-d/2),self.p3(u+side*w/2,base+rise,v),self.p3(u+side*w/2,base,v+d/2)],col)
    def vault(self,u,v,w,d,h,rise,wall,glass=False):
        self.shell(u,v,w,d,h,'Glass' if glass else 'Factory',wall,IRON)
        def rib(a,k):return (u+w*.5*math.cos(a),h+rise*math.sin(a),v+k)
        for i in range(10):
            a=i*math.pi/10;b=(i+1)*math.pi/10
            self.s.face([self.p3(*rib(a,-d/2)),self.p3(*rib(b,-d/2)),self.p3(*rib(b,d/2)),self.p3(*rib(a,d/2))],wall if i%2 else GLASS if glass else '#465665',n=(math.cos((a+b)/2),math.sin((a+b)/2),0))
            for j in [-.5,-.25,0,.25,.5]:self.tube(rib(a,d*j),rib(b,d*j),.22,self.q if j==.5 else '#a29c87','Neon' if j==.5 else 'Paint')
    def sign(self,word,u,h,v,w,angle=.45):
        # An inclined enamel fascia keeps the lettering readable from above.
        row=list(SIGNS).index(word);n=len(SIGNS);ht=max(1.8,min(w*.23,5.2))
        self.box(u,h-.3,v-.45,w+.9,.45,2.5,INK)
        xyz=[self.p3(u-w/2,h+ht,v-ht*angle),self.p3(u+w/2,h+ht,v-ht*angle),self.p3(u+w/2,h,v),self.p3(u-w/2,h,v)]
        self.s.face(xyz,'#ffffff','Lettering',[(0,row/n),(1,row/n),(1,(row+1)/n),(0,(row+1)/n)],(0,.64,.77))
        self.tube((u-w/2,h-.1,v),(u+w/2,h-.1,v),.18,self.p,'Neon')
    def move(self,part,pivot,axis,pose):
        self.s.moving(self.name+' '+part,self.p3(*pivot),axis,pose)
    def flag(self,u,h,v,span=3):
        self.tube((u,.2,v),(u,h+.6,v),.15,BONE)
        self.s.face([self.p3(u,h,v),self.p3(u+span,h-.6,v+.4),self.p3(u,h-1.5,v)],self.p)
    def wheel(self,u,h,v,r,axis='z',period=8):
        self.move('wheel '+str(u),(u,h,v),(0,0,1) if axis=='z' else (0,1,0),lambda t:((0,0,0),TAU*t/period))
        self.ring(u,h,v,r,self.p,width=.48,axis=axis)
        for k in range(10):
            a=k*TAU/10;end=(u+r*math.cos(a),h+r*math.sin(a),v) if axis=='z' else (u+r*math.cos(a),h,v+r*math.sin(a))
            self.tube((u,h,v),end,.28,self.q)
        self.static()
    def awning(self,u,v,w,base):
        for j in range(6):
            self.box(u+w*((j+.5)/6-.5),base,v,w/6,.34,3.1,self.p if j%2 else '#dfcaa2')
    def tree(self,u,v,h=5):
        self.drum(u,.12,v,.27,h*.59,'#926b52',n=5)
        self.drum(u,h*.43,v,h*.37,h*.46,'#375e55',n=7,tip=h*.42)
        self.drum(u,h*.88,v,h*.42,h*.32,'#50836a',n=7,tip=h*.1)

def architecture(b,s,net):
    x,z=b['at'];style=b['style'];L=Lot(s,x,z,b['color'],b['second'],b['name']);p,q=L.p,L.q
    if style in ('bank_west','bank_east'):
        # Each tower occupies its own surveyed frontage across from the square.
        L.shell(0,0,15,23,14,'Deco','#cfac7e','#514954')
        for w,d,h,base in [(13,19,12,14),(10,15,8,26),(7,10,5,34)]:
            L.shell(0,0,w,d,h,'Glass','#72b8b3','#365766',base)
            L.box(0,base+h,0,w+.25,.42,d+.25,p,'Neon')
        for dx in [-5,5]:L.box(dx,2,11.65,.45,12,.5,q,'Neon')
        if style=='bank_east':L.drum(0,39,0,3.2,4,p,'Neon',n=8,tip=.3)
        L.sign('EXCHANGE',0,6,11.8,14)
    elif style=='clock':
        for i in range(3):L.box(0,.1+i*.18,7-i*1.2,22-i*3,.22,1.6,'#847777')
        L.drum(0,.11,15,6.0,.23,'#62656b',n=36)
        L.ring(0,.39,15,5.8,q,width=.16,n=36)
        for tick in range(12):
            a=TAU*tick/12;L.tube((4.9*math.sin(a),.42,15+4.9*math.cos(a)),(5.5*math.sin(a),.42,15+5.5*math.cos(a)),.16,BONE)
        L.move('plaza minute hand',(0,.55,15),(0,1,0),lambda t:((0,0,0),TAU*t/24))
        L.tube((0,.55,15),(0,.56,10.4),.24,p,'Neon');L.static()
        L.tube((0,.51,15),(-2.7,.53,13.3),.29,q,'Neon')
        L.move('exchange ticker',(0,17,0),(0,1,0),lambda t:((0,0,0),TAU*t/24))
        for k in range(16):
            a=k*TAU/16;L.box(8*math.cos(a),16.8,8*math.sin(a),2.3,.55+(k%3)*.3,.6,p if k%3 else q,'Hologram',-a)
    elif style=='diamond':
        # Contoured grandstand follows the outfield; the diamond remains open.
        for k in range(13):
            a=math.pi*1.13+k*math.pi*.74/12
            for tier in range(4):
                r=22+tier*1.4;u=r*math.cos(a);v=r*.83*math.sin(a)
                L.box(u,.3+tier*.7,v,4.8,.68,1.35,'#347d69' if k%3 else '#bf825e',angle=-a+math.pi/2)
        for u in [-23,23]:
            L.flag(u,13,-9);L.box(u,11,-9,5.2,.4,1.1,'#edffe7','Neon')
        L.sign('LAST INNING',0,7,-19,22)
        # Scoreboard and spectators are part of the field from every camera.
        L.sign('HOME  3    GUEST  2',0,5.2,-19,19)
        crowd=random.Random(774)
        for k in range(13):
            a=math.pi*1.13+k*math.pi*.74/12
            for tier in range(4):
                for offset in [-.043,.035]:
                    if crowd.random()<.38:continue
                    r=22+tier*1.4;u=r*math.cos(a+offset);v=r*.83*math.sin(a+offset)
                    L.box(u,1.1+tier*.7,v,.59,.63,.52,crowd.choice([q,p,'#ef9975','#78a8af','#c4b6a4']))
        for side in [-1,1]:
            for j in range(5):
                u=side*(5+j*4.4);v=-21+j*1.55
                L.box(u,.15,v,4.65,1.25,.43,'#347461',angle=side*.27)
        for u,v in [(-18,12),(18,12)]:
            L.box(u,.12,v,5.6,2.3,3.8,'#a27266');L.awning(u,v+1.2,5.8,2.7)

        L.move('game ball',(0,1,5),(0,1,0),lambda t:((19*math.sin(math.pi*(t%6)/6)**2,14*math.sin(math.pi*(t%6)/6)**2,-23*math.sin(math.pi*(t%6)/6)**2),0))
        L.drum(0,.8,5,.65,.8,'#ffeb96','Hologram',n=10)
        for j,(u,v) in enumerate([(0,-3),(-7,0),(7,0),(-10,-10),(12,-11)]):
            L.move('fielder '+str(j),(u,0,v),(0,1,0),lambda t,j=j:((1.7*wave(t+j,6),0,1.1*wave(t+j,12)),0))
            L.box(u,.3,v,.85,1.1,.72,'#ff884b' if j%2 else '#6ee1bf');L.box(u,1.42,v,.58,.5,.55,BONE)
    elif style=='stacks':
        for side in [-1,1]:
            L.vault(side*24,-1,9,23,5,3,'#af6152')
            L.tube((side*24,9,-6),(side*13,11,-6),.85,COPPER)
        L.shell(0,12,35,9,5,'Factory','#ba7755','#553e48')
        L.sign('THREE SISTERS',0,5.7,17,29)
        for i,h in enumerate([25,36,29]):
            u=(i-1)*13
            L.move('steam '+str(i),(u,h+6,0),(0,1,0),lambda t,i=i:((.9*wave(t+i,8),1.5*wave(t+i,6),0),TAU*t/(12 if i%2 else 8)))
            for k in range(7):
                a=k*.77+i;r=1+k*.36
                L.ring(u+math.cos(a)*r,h+8+k*1.35,math.sin(a)*r,1.1+k*.24,['#ff8248','#ffa976','#ed8b9c'][i],'Hologram',.22,n=12)
        # Ramped slat conveyor out to the loading bay.
        for rail in [-1,1]:L.tube((-19,4,15+rail),(-31,1.4,22+rail),.3,IRON)
        for n in range(12):
            f=n/11;L.tube((-19-12*f,4-2.6*f,14+7*f),(-19-12*f,4-2.6*f,16+7*f),.15,'#b38c72')
        L.move('dispatch crate',(-19,4.2,15),(0,1,0),lambda t:((-11*(.5-.5*wave(t+1.5,6)),-2.4*(.5-.5*wave(t+1.5,6)),6.4*(.5-.5*wave(t+1.5,6))),0))
        L.box(-19,4.2,15,1.9,1.4,1.65,'#d7a16c');L.static()
        for i in range(3):
            u=-7+7*i;L.move('press '+str(i),(u,6,13),(0,1,0),lambda t,i=i:((0,1.8+1.6*wave(t+i,3),0),0))
            L.drum(u,6,13,1.35,2.3,q,'Neon',n=8)
    elif style in ('tank','allotment','glass'):
        if style=='tank':
            for side in [-1,1]:L.vault(side*17,3,10,17,2.8,4,'#6eab88',True)
            L.box(0,.1,11,22,.14,4,'#448d90');L.ring(0,19,0,8.65,p,width=.42)
        elif style=='allotment':
            for u in [-18,-6,6,18]:
                for v in [-8,5,18]:
                    L.box(u,.1,v,9,.45,7,'#75594f')
                    for k in [-2.5,0,2.5]:L.box(u+k,.55,v,1.15,.5,6.2,'#82ab5e' if k else '#c59c53')
            L.vault(17,-17,15,8,2.5,3,GLASS,True)
        else:
            for u in [-16,0,16]:
                L.vault(u,-4,13,23,4+(u==0)*3,7,'#488a8b',True)
                L.box(u,4.2,8,11,.52,1.3,p,'Neon')
            L.sign('GLASSWORKS',0,5,10,21)
        L.move('irrigator',(-12,3,2),(0,1,0),lambda t:((0,0,0),TAU*t/8))
        for j in [-1,1]:L.tube((-12,3,2),(-12+j*5,3.1,2),.2,q,'Neon')
    elif style in ('terrace','gable','alley'):
        for i in range(5 if style!='alley' else 4):
            u=(i-2)*9;v=(-6+(i%2)*3) if style!='alley' else -9
            h=(5+i%3*2) if style!='alley' else (9+i%2*3)
            L.shell(u,v,8.3,12,h,'Tenement' if style=='alley' else 'Brick',['#de8d78','#9fabbc','#c6ab8f'][i%3], '#654d59')
            if style=='alley':
                for f in [3,6,9]:L.box(u,f,v+6.5,5,.25,1.65,IRON);L.tube((u-2.2,f+1,v+7.2),(u+2.2,f+1,v+7.2),.1,q)
            else:
                L.gable(u,v,8.7,12.4,h,3.5,p if i==2 else '#846475')
                L.awning(u,v+6,5,h*.45);L.box(u,h+1,v-1,1.1,2.6,1,'#936b66')
        L.move('wash',(0,7,5),(1,0,0),lambda t:((0,0,0),.17*wave(t,6)))
        for i in range(9):L.box(i*3-12,5.5,5,1.7,1.5,.11,[p,q,BONE][i%3])
    elif style in ('turntable','bus','auction','quay','fish'):
        if style=='turntable':
            L.sign('ROUNDHOUSE 7',0,4,8,21);L.move('rotary bridge',(0,1,1),(0,1,0),lambda t:((0,0,0),.95*wave(t,24)))
            L.box(0,1.3,1,24,.46,2.8,IRON)
            for d in [-.85,.85]:L.box(0,1.82,1+d,23,.19,.16,p,'Neon')
        elif style=='bus':
            for u in [-15,0,15]:
                L.vault(u,-5,13,22,5,3,'#6694ac');L.box(u,2.1,6,8,1.9,.3,'#183947')
            L.sign('UNION TERMINAL',0,6.3,7,24)
            L.move('shuttle',(0,0,8),(0,1,0),lambda t:((12*wave(t,12),0,0),0))
            L.box(0,.45,8,7,1.8,2.6,p);L.box(0,1.5,8,6.5,.7,2.7,'#7aadc0')
        elif style=='fish':
            for i in range(4):L.vault(-13+i*9,-4,8.6,21,4,3.8,'#3f9790')
            L.sign('FISH EXCHANGE',0,5,8,23)
            L.move('fish sign',(0,14,0),(0,1,0),lambda t:((0,.7*wave(t,6),0),.6*wave(t,8)))
            for i in range(12):
                a=i*TAU/12;b2=(i+1)*TAU/12
                L.tube((7*math.cos(a),14+2.8*math.sin(a),0),(7*math.cos(b2),14+2.8*math.sin(b2),0),.38,p,'Hologram')
            for h in [11,17]:L.tube((-6,14,0),(-10,h,0),.38,q,'Hologram')
        else:
            L.vault(-14,-4,17,20,6,3.5,'#70879b')
            for i in range(8):
                u=3+i%3*6;v=-9+(i//3)*6;col=['#b36350','#426d88','#bb945a'][i%3]
                L.box(u,0,v,5,2.7+(i%2)*2,4.5,col)
                for k in [-1.3,0,1.3]:L.box(u+k,.4,v+2.27,.15,2,.13,'#cf9479')
            crane(s,x+9,z+4);L.static()
            L.move('load',(15,5,1),(0,1,0),lambda t:((0,2.4*wave(t,8),0),.18*wave(t,12)))
            L.box(15,4.5,1,3.5,2.5,3,q);L.tube((15,7,1),(15,14,1),.1,IRON)
    elif style in ('school','press','motor','radio','dynamo'):
        if style=='school':
            L.shell(-5,-4,28,14,9,'Brick','#ce967d','#5a6270');L.shell(10,-6,10,15,14,'Deco','#bdb5a4')
            L.gable(-5,-4,29,15,9,3,'#935c5b');L.sign('LANTERN SCHOOL',-6,7,4,19)
            for u in [-16,12]:L.flag(u,10,8)
        elif style=='press':
            L.shell(0,-3,34,19,7,'Factory','#a69589')
            for i in range(5):L.gable(-13+i*6.5,-3,6.5,18,7,4,GLASS)
            L.sign('NIGHT EDITION',0,7,7,24)
            for u in [-8,8]:L.wheel(u,10,-1,3.5,period=6)
        elif style=='motor':
            L.shell(-14,-5,10,22,6,'Hotel','#d8a28c');L.shell(4,-13,27,7,6,'Hotel','#d8a28c')
            L.box(1,.25,0,13,.22,7,'#39afb2');L.ring(15,12,0,3.6,p,axis='z');L.flag(15,12,0)
        elif style=='radio':
            for level,(w,d,h,y) in enumerate([(24,19,13,0),(18,15,14,13),(12,10,12,27),(7,7,5,39)]):
                L.shell(0,-5,w,d,h,'Deco','#cfa48e','#5d5168',y);L.box(0,y+h,-5,w+.3,.42,d+.3,q,'Neon')
            L.sign('RADIO 77',0,15,4,16);L.tube((0,44,-5),(0,54,-5),.55,p,'Neon')
        else:
            for u in [-16,0,16]:
                L.drum(u,0,-4,4.2,4,'#425571');L.drum(u,4,-4,1.3,10,'#b48c6e')
                for h in [5,7,9,11,13]:L.ring(u,h,-4,2.6,p,width=.28)
            L.sign('DYNAMO',0,1,11,16)
        if style!='press':
            L.move('beacon',(0,15,-5),(0,1,0),lambda t:((0,0,0),TAU*t/6))
            h=54 if style=='radio' else 15
            L.tube((0,h,-5),(5,h,-5),.3,p,'Hologram')
    elif style in ('comet','arcade','theatre','bowling','bazaar'):
        if style=='comet':
            L.box(0,3,-11,29,12,1.7,INK);L.sign('BLUE COMET',0,10,-9,25)
            for j in range(3):
                for k in range(4):
                    u=(k-1.5)*7;v=2+j*3;L.box(u,.4,v,3.6,1,1.6,[p,'#845e77','#ca8867'][j],angle=.1)
            L.move('shooting star',(0,9,-9),(0,1,0),lambda t:((9*wave(t,6),2.4*wave(t,6),0),0))
            L.tube((-3,8,-9),(0,10,-9),.5,q,'Hologram')
        elif style=='bazaar':
            for row in [-1,1]:
                for i in range(5):
                    u=(i-2)*7;v=row*6;L.box(u,.4,v,5,1.1,2.6,'#98577a');L.awning(u,v,5.8,3.5)
            for u in [-17,17]:L.tube((u,0,0),(u,7,0),.25,COPPER)
            L.tube((-17,6,0),(17,6,0),.1,BONE)
            for k in range(11):L.drum(-15+k*3,4.9,0,.67,.95,p if k%2 else q,'Neon',n=8)
        elif style=='arcade':
            L.vault(0,-4,24,24,6,7,'#876897',True)
            for u in [-15,15]:L.shell(u,-2,5,24,8,'Deco','#ce8a97');L.box(u,8,-2,4,.45,23,p,'Neon')
            L.sign('SILVER RIBBON',0,6,9,23)
        elif style=='theatre':
            L.shell(0,-5,28,19,12,'Deco','#bc879d','#695371')
            L.shell(0,-10,20,8,9,'Brick','#997794','#795776',12)
            for side in [-1,1]:
                L.drum(side*13,0,5,3.3,15,'#c18d97',n=12);L.drum(side*13,15,5,3.5,1.3,q,'Neon',n=12)
            L.box(0,6.4,6,29,1.3,6.8,'#c3608a');L.box(0,7.7,6,29,.35,7,q,'Neon')
            for i in range(9):
                a=(i-4)*.22;L.tube((0,10,7),(15*math.sin(a),10+9*math.cos(a),7),.52,p if i%2 else q,'Neon')
            L.sign('PEACOCK',0,8,9,22)
        else:
            L.vault(0,-4,28,19,6,5,'#9e7181');L.sign('VELVET BOWL',0,6,7,23)
            for i in [-1,0,1]:
                L.drum(i*4,11,-3,1.1,3.8,BONE,n=10,tip=.52);L.drum(i*4,14.8,-3,.65,1.25,p,'Neon')
            L.wheel(0,17,-3,5,axis='y',period=8)
        if style in ('arcade','theatre','bazaar'):
            L.move('ticket fan',(0,15,2),(0,1,0),lambda t:((0,1.0*wave(t,6),0),TAU*t/12))
            for k in [-1,0,1]:L.box(k*3.2,15-abs(k),2,2.7,4,.26,[q,p,q][k+1],'Hologram',k*.23)
    elif style in ('fan','wheel','levee','baths'):
        if style=='baths':
            L.vault(-13,-4,14,22,6,6,'#44948b',True)
            for u,r in [(7,7.5),(18,3.5)]:
                L.drum(u,.1,-2,r,.35,'#30a6af',n=32);L.ring(u,.55,-2,r,p,width=.45)
            L.sign('NEON BATHS',-12,6,8,15)
        elif style=='levee':
            for k in range(5):
                L.box(0,k*.6,13-k*3.2,36-k*2,.65,3.2,'#80747c');L.box(0,k*.6+.6,14-k*3.2,31-k*2,.10,.17,p,'Neon')
            for u in [-16,16]:L.flag(u,9,-8)
        elif style=='wheel':
            L.shell(-13,-3,14,21,7,'Factory','#aa7869');L.wheel(5,8,3.25,7.35,period=12)
            for i in range(4):L.tube((-16,2+i*1.2,8),(-4,2+i*1.2,8),.46,q)
        else:
            for u in [-16,16]:
                for v in [-10,1,10]:L.tree(u,v,6.2)
            L.box(0,.1,9,18,.3,3,'#3d8996')
        if style!='wheel':
            L.move('water lights',(0,1,0),(0,1,0),lambda t:((0,.64+.6*wave(t,3),0),TAU*t/12))
            for k in range(6):
                a=k*TAU/6;L.drum(5*math.cos(a),1,5*math.sin(a),.38,2.1,p,'Hologram',n=6)
    L.static()
