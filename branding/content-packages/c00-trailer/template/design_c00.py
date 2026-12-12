# c00 trailer: instagram carousel, itch/discord cover and the masked table-closed still. stills come from trailer v8.
import sys; sys.path.insert(0,'/tmp/c00/tpl')
from collection import load, place, ticket
from PIL import Image, ImageDraw, ImageFont, ImageFilter
REPO='/home/claude/erikjpet/beatthehouse'; ITEMS=REPO+'/assets/art/items/'
FONT=REPO+'/assets/fonts/young_serif/YoungSerif-Regular.ttf'
LOGO=Image.open(REPO+'/assets/art/ui/beat_the_house_logo.png').convert('RGBA')
G0=(11,4,32); G1=(22,10,54); CREAM=(254,246,221); CYAN=(20,239,243); MUTE=(170,160,200)
ST=sys.argv[1]; OUT=sys.argv[2]
f=lambda s: ImageFont.truetype(FONT,s)
def grad(w,h):
    im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
    for y in range(h):
        t=y/(h-1); d.line([(0,y),(w,y)],fill=tuple(int(G0[i]+(G1[i]-G0[i])*t) for i in range(3)))
    return im.convert('RGBA')
def logo(w): return LOGO.resize((w,round(LOGO.height*w/LOGO.width)),Image.NEAREST)
def ctext(d,y,t,s,fill,w,x0=0):
    ft=f(s); d.text((x0+(w-d.textlength(t,font=ft))/2,y),t,font=ft,fill=fill)
def item(n,px):
    i=Image.open(ITEMS+n+'.png').convert('RGBA'); i=i.crop(i.getbbox()); k=max(1,round(px/i.width)); return i.resize((i.width*k,i.height*k),Image.NEAREST)
# masked table-closed still: blur chip counts and side-bet amounts
tc=Image.open(f'{ST}/s_48.5.png').convert('RGB')
for b in [(0,570,1335,612),(260,870,410,940),(820,870,950,940)]:
    tc.paste(tc.crop(b).filter(ImageFilter.GaussianBlur(14)),b[:2])
tc.save(f'{ST}/s_48.5_masked.png')
CROPS={'s_12.5':(0,20,1920,1000),'s_42.5':(90,150,1830,1129),'s_16.5':(200,95,1720,950),'s_30.5':(0,0,1920,1080),
       'f_25.3':(240,0,1920,945),'s_33.0':(0,0,1920,1080),'f_40.5':(40,30,1520,862),'s_48.5_masked':(0,20,1620,931),'f_44.5':(165,30,1756,925)}
def still(n,w,h):
    s=Image.open(f'{ST}/{n}.png').convert('RGB'); c=CROPS[n]; c=(c[0],c[1],c[2],min(c[3],s.height)); s=s.crop(c)
    r=max(w/s.width,h/s.height); s=s.resize((round(s.width*r),round(s.height*r)),Image.LANCZOS)
    x=(s.width-w)//2; y=(s.height-h)//2; return s.crop((x,y,x+w,y+h))
def packs(w,h):
    p=Image.new('RGBA',(w,h),(44,46,40,255))
    for k,n in enumerate(['pack_roadside_sealed','pack_neon_sealed','pack_sunday_sealed']):
        place(p,load(n,h=round(h*0.8)),w*(k+0.5)/3,h/2,[-6,0,6][k],12,(6,10))
    return p.convert('RGB')
def frame(im,box,n):
    x,y,w,h=box; im.paste(packs(w,h) if n=='packs' else still(n,w,h),(x,y)); ImageDraw.Draw(im).rectangle([x-5,y-5,x+w+4,y+h+4],outline=CYAN,width=4)
IW,IH=1080,1350; N=6
def footer(d,n):
    d.line([(60,1250),(1020,1250)],fill=(60,45,100),width=2)
    d.text((60,1272),'beatthehouse.itch.io',font=f(30),fill=MUTE)
    t=f'{n} / {N}'; d.text((1020-d.textlength(t,font=f(30)),1272),t,font=f(30),fill=MUTE)
def head(im,h,b):
    d=ImageDraw.Draw(im); d.text((60,62),h,font=f(64),fill=CREAM); d.text((60,160),b,font=f(36),fill=MUTE); return d
# slide 1: logo + collection
s=grad(IW,IH); d=ImageDraw.Draw(s); s.alpha_composite(logo(720),((IW-720)//2,100))
ctext(d,410,'official trailer',80,CREAM,IW); ctext(d,515,'casino roguelike',40,MUTE,IW)
for n,a in [("place(s,ticket('booster_neon_ticket1',1,0.62),300,760,12)",0),("place(s,ticket('pack_roadside_ticket0',1,0.62),790,760,-12)",0),
            ("place(s,load('booster_neon_sealed',w=600),540,880,0,24,(14,26))",0),("place(s,load('bundle_sunday_sealed',w=380),240,1030,-6,22,(14,24))",0),
            ("place(s,load('pack_roadside_sealed',h=400),860,1020,7,22,(14,24))",0),("place(s,ticket('pack_neon_ticket1',1,0.42),540,1120,3)",0),
            ("place(s,item('cheap_sunglasses',150),130,690,-10)",0),("place(s,item('poker_chip',110),960,660,8)",0),
            ("place(s,item('marked_cards',130),720,1150,-6)",0),("place(s,item('loaded_dice',100),380,1160,10)",0)]: exec(n)
footer(d,1); s.convert('RGB').save(OUT+'/ig_01.png')
SL=[(2,'travel the city','every stop has its own games.','s_12.5','the bar','s_42.5','the city by night'),
    (3,'play the games','tickets, blackjack, roulette and more.','packs','open ticket packs','s_30.5','spin the wheel'),
    (4,'cheat to win','every table has a cheat.','f_25.3','peek at the hidden card','s_33.0','place a late chip'),
    (5,'watch the heat','too much and they close the table.','f_40.5','every cheat adds heat','s_48.5_masked','table closed')]
for n,h,b,a,la,c,lc in SL:
    im=grad(IW,IH); d=head(im,h,b)
    frame(im,(180,250,720,405),a); ctext(d,672,la,32,CREAM,IW)
    frame(im,(180,740,720,405),c); ctext(d,1162,lc,32,CREAM,IW)
    footer(d,n); im.convert('RGB').save(OUT+f'/ig_0{n}.png')
im=grad(IW,IH); d=head(im,'reach the grand casino','beat the house.')
frame(im,(60,260,960,540),'f_44.5'); im.alpha_composite(logo(560),((IW-560)//2,900))
ctext(d,1150,'free in browser. no real money.',36,MUTE,IW); footer(d,6); im.convert('RGB').save(OUT+'/ig_06.png')
print('ok')
