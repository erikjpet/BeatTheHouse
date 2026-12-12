import sys, json
sys.path.insert(0,'/home/user/scripts')
from collection import cluster, load as aload, place, ticket as aticket
from PIL import Image, ImageDraw, ImageFont, ImageFilter
REPO='/home/claude/erikjpet/beatthehouse'
FONT=REPO+'/assets/fonts/young_serif/YoungSerif-Regular.ttf'
LOGO=Image.open(REPO+'/assets/art/ui/beat_the_house_logo.png').convert('RGBA')
OUT=sys.argv[1]; ST=sys.argv[2]; PLAN=json.load(open(sys.argv[3]))
def S(n): return f'{ST}/{n}.png'
G0=(11,4,32); G1=(22,10,54); CREAM=(254,246,221); CYAN=(20,239,243); YEL=(254,229,123); MUTE=(170,160,200)
def f(s): return ImageFont.truetype(FONT,s)
def grad(w,h):
    im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
    for y in range(h):
        t=y/(h-1); d.line([(0,y),(w,y)],fill=tuple(int(G0[i]+(G1[i]-G0[i])*t) for i in range(3)))
    return im.convert('RGBA')
def logo(w): return LOGO.resize((w,round(LOGO.height*w/LOGO.width)),Image.NEAREST)
def ctext(d,y,txt,size,fill,w,x0=0):
    ft=f(size); tw=d.textlength(txt,font=ft); d.text((x0+(w-tw)/2,y),txt,font=ft,fill=fill)
def frame(im,box,still=None,crop=None):
    x,y,w,h=box; d=ImageDraw.Draw(im)
    if still is not None:
        src=Image.open(still).convert('RGBA')
        if crop: src=src.crop(crop)
        im.paste(src.resize((w,h),Image.LANCZOS),(x,y))
    d.rectangle([x-5,y-5,x+w+4,y+h+4],outline=CYAN,width=4)
PACK=(700,120,1220,960)  # sealed pack art in a 1920x1080 capture
SERIES=[('road','roadside lottery'),('neon','neon nights'),('sun','sunday edition')]

# ---- horizontal (1920x1080): gameplay 1536x864 at (192,184), caption above
HW,HH=1920,1080
hb=grad(HW,HH); frame(hb,(192,184,1536,864)); hb.save(OUT+'/h_base.png')
def hcap(c,s,path):
    o=Image.new('RGBA',(HW,HH),(0,0,0,0)); d=ImageDraw.Draw(o)
    ctext(d,30,c,60,CREAM,HW); ctext(d,116,s,32,MUTE,HW); o.save(path)
for i,c in enumerate(PLAN['walk']): hcap(c['cap'],c['sub'],OUT+f'/w_cap{i:02d}.png')
for i,c in enumerate(PLAN['reel']): hcap(c['cap'],c['sub'],OUT+f'/hr_cap{i:02d}.png')
# ---- vertical (1080x1920): gameplay 1000x563 at (40,700)
W,H=1080,1920
vb=grad(W,H); vb.alpha_composite(logo(600),((W-600)//2,190)); d=ImageDraw.Draw(vb)
vt=vb.copy(); frame(vt,(40,700,1000,1125)); vt.save(OUT+'/v_base_tall.png')
frame(vb,(40,700,1000,563)); ctext(d,1312,'the ticket shelf',36,YEL,W); vb.save(OUT+'/v_base.png')
for i,c in enumerate(PLAN['reel']):
    o=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(o)
    ctext(d,505,c['cap'],68,CREAM,W); ctext(d,605,c['sub'],36,MUTE,W); o.save(OUT+f'/v_cap{i:02d}.png')
def endcard(w,h,lw,ty,cta):
    im=grad(w,h); d=ImageDraw.Draw(im); L=logo(lw); im.alpha_composite(L,((w-lw)//2,ty))
    y=ty+L.height+70; ctext(d,y,'the ticket shelf',64,CREAM,w)
    d.line([(w/2-90,y+110),(w/2+90,y+110)],fill=CYAN,width=4)
    ctext(d,y+140,'casino roguelike · free in browser',38,MUTE,w); ctext(d,y+200,'beatthehouse.itch.io',44,YEL,w)
    if cta: ctext(d,y+290,cta,34,CREAM,w)
    return im
endcard(1080,1920,780,600,None).convert('RGB').save(OUT+'/v_end.png')
endcard(1920,1080,760,170,None).convert('RGB').save(OUT+'/h_end.png')
endcard(1920,1080,760,170,None).convert('RGB').save(OUT+'/h_end_plain.png')
def packs_row(im,x,y,pw,gap,names=True,size=34):
    d=ImageDraw.Draw(im); ph=round(pw*840/520)
    for k,(n,label) in enumerate(SERIES):
        px=x+k*(pw+gap); frame(im,(px,y,pw,ph),S(n),PACK)
        if names: ctext(d,y+ph+22,label,size,CREAM,pw,px)
    return ph
# intro card (walkthrough opener)
ic=grad(HW,HH); d=ImageDraw.Draw(ic); L=logo(640); ic.alpha_composite(L,(120,250))
d.text((122,250+L.height+50),'the ticket shelf',font=f(88),fill=CREAM)
d.line([(126,250+L.height+175),(306,250+L.height+175)],fill=CYAN,width=5)
d.text((122,250+L.height+200),'collect, scratch and trade tickets',font=f(42),fill=MUTE)
ic.alpha_composite(cluster(1000,688),(880,200)); ic.convert('RGB').save(OUT+'/h_intro.png')
# cover / thumbnail
def cover(sub):
    im=grad(HW,HH); d=ImageDraw.Draw(im); L=logo(620); im.alpha_composite(L,(110,230))
    d.text((112,230+L.height+50),'the ticket shelf',font=f(92),fill=CREAM)
    d.line([(116,230+L.height+180),(296,230+L.height+180)],fill=CYAN,width=5)
    d.text((112,230+L.height+205),sub,font=f(44),fill=MUTE)
    im.alpha_composite(cluster(1040,715),(850,190)); return im.convert('RGB')
cover('collect, scratch and trade tickets').save(OUT+'/cover_1920x1080.png')
th=grad(HW,HH); d=ImageDraw.Draw(th); L=logo(600); th.alpha_composite(L,(80,250))
d.text((82,250+L.height+50),'the ticket shelf',font=f(92),fill=CREAM)
d.line([(86,250+L.height+180),(266,250+L.height+180)],fill=CYAN,width=5)
d.text((82,250+L.height+205),'full walkthrough',font=f(48),fill=MUTE)
th.alpha_composite(cluster(1180,811),(740,140)); th.convert('RGB').resize((1280,720),Image.LANCZOS).save(OUT+'/thumb_1280x720.png')
# itch still: three series
sr=grad(HW,HH); d=ImageDraw.Draw(sr); ctext(d,70,'three ticket series',64,CREAM,HW)
packs_row(sr,(HW-3*400-2*80)//2,200,400,80,True,40); sr.convert('RGB').save(OUT+'/three_series_1920x1080.png')
# ---- instagram carousel 1080x1350
IW,IH=1080,1350; N=2+len(PLAN['slides'])
def footer(im,d,n):
    d.line([(60,1250),(1020,1250)],fill=(60,45,100),width=2)
    d.text((60,1272),'beatthehouse.itch.io',font=f(30),fill=MUTE)
    t=f'{n} / {N}'; d.text((1020-d.textlength(t,font=f(30)),1272),t,font=f(30),fill=MUTE)
def head(im,h,b):
    d=ImageDraw.Draw(im); d.text((60,62),h,font=f(64),fill=CREAM); d.text((60,160),b,font=f(36),fill=MUTE); return d
s1=grad(IW,IH); d=ImageDraw.Draw(s1); s1.alpha_composite(logo(720),((IW-720)//2,110))
ctext(d,420,'the ticket shelf',78,CREAM,IW); ctext(d,525,'collect, scratch and trade tickets',38,MUTE,IW)
s1.alpha_composite(cluster(1040,715),(20,560)); footer(s1,d,1); s1.convert('RGB').save(OUT+'/ig_01.png')
s2=grad(IW,IH); d=head(s2,'three ticket series','each pack holds two tickets.')
for k,(pk,tk,label) in enumerate([('pack_roadside_sealed','pack_roadside_ticket1','roadside lottery'),
        ('pack_neon_sealed','pack_neon_ticket0','neon nights'),('pack_sunday_sealed','pack_sunday_ticket1','sunday edition')]):
    cx=60+150+k*330
    place(s2,aload(pk,h=470),cx,480,0,18,(10,18))
    place(s2,aticket(tk,0.82),cx,930,0,14,(8,14))
    ctext(d,1160,label,32,CREAM,300,cx-150)
footer(s2,d,2); s2.convert('RGB').save(OUT+'/ig_02.png')
def fit(n,bw,bh):
    im=aload(n); r=min(bw/im.width,bh/im.height); return im.resize((round(im.width*r),round(im.height*r)),Image.LANCZOS)
SPECIAL={}
def bb_slide(im,d):
    for sealed,opened,title,y in [('bundle_sunday_sealed','bundle_sunday_side1','a bundle holds two packs',250),
                                  ('booster_neon_sealed','booster_neon_opened','a box holds four packs',740)]:
        ctext(d,y,title,36,CREAM,IW)
        for n,lab,cx,bw in [(sealed,'sealed',250,380),(opened,'opened',760,560)]:
            place(im,fit(n,bw,320),cx,y+240,0,18,(10,18)); ctext(d,y+420,lab,30,MUTE,200,cx-100)
SPECIAL['bundles and boxes']=bb_slide
def scr_slide(im,d):
    frame(im,(110,260,860,921),S('scratch3'))
SPECIAL['scratch or keep']=scr_slide
for n,h,b,a,c,la,lc in PLAN['slides']:
    im=grad(IW,IH); d=head(im,h,b)
    if h in SPECIAL:
        SPECIAL[h](im,d); footer(im,d,n); im.convert('RGB').save(OUT+f'/ig_0{n}.png'); continue
    frame(im,(180,250,720,405),S(a)); ctext(d,672,la,32,CREAM,IW)
    frame(im,(180,740,720,405),S(c)); ctext(d,1162,lc,32,CREAM,IW)
    footer(im,d,n); im.convert('RGB').save(OUT+f'/ig_0{n}.png')
print('ok')
# horizontal sealed / opened still for the itch devlog and discord
hb=grad(1920,1080); hd=ImageDraw.Draw(hb)
for k,(sealed,opened,title) in enumerate([('bundle_sunday_sealed','bundle_sunday_side1','bundles hold two packs'),
                                          ('booster_neon_sealed','booster_neon_opened','boxes hold four')]):
    x0=k*960
    ctext(hd,150,title,52,CREAM,960,x0)
    for n,lab,cx,bw in [(sealed,'sealed',x0+215,290),(opened,'opened',x0+655,430)]:
        place(hb,fit(n,bw,420),cx,540,0,18,(10,18)); ctext(hd,790,lab,36,MUTE,300,cx-150)
hd.line([(960,220),(960,900)],fill=(60,40,110),width=2)
hb.convert('RGB').save(OUT+'/bundles_boxes_1920x1080.png')
print('ok2')
