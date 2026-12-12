import sys; sys.path.insert(0,'/tmp/c00/tpl')
from collection import load, place, ticket
from PIL import Image, ImageDraw, ImageFont, ImageFilter
REPO='/home/claude/erikjpet/beatthehouse'; ITEMS=REPO+'/assets/art/items/'
FONT=REPO+'/assets/fonts/young_serif/YoungSerif-Regular.ttf'
LOGO=Image.open(REPO+'/assets/art/ui/beat_the_house_logo.png').convert('RGBA')
G0=(11,4,32); G1=(22,10,54); CREAM=(254,246,221); CYAN=(20,239,243); MUTE=(170,160,200)
f=lambda s: ImageFont.truetype(FONT,s)
W,H=1920,1080
im=Image.new('RGB',(W,H)); d=ImageDraw.Draw(im)
for y in range(H):
    t=y/(H-1); d.line([(0,y),(W,y)],fill=tuple(int(G0[i]+(G1[i]-G0[i])*t) for i in range(3)))
im=im.convert('RGBA')
def card(src,w,crop):
    s=Image.open(src).convert('RGBA').crop(crop); h=round(s.height*w/s.width); s=s.resize((w,h),Image.LANCZOS)
    b=6; c=Image.new('RGBA',(w+2*b,h+2*b),CYAN+(255,)); c.paste(s,(b,b)); return c
def item(n,px):
    i=Image.open(ITEMS+n+'.png').convert('RGBA'); i=i.crop(i.getbbox()); k=max(1,round(px/i.width)); return i.resize((i.width*k,i.height*k),Image.NEAREST)
P=dict(ST(*a) for a in []) if False else None
exec(open('/tmp/c00/tpl/layout.py').read())
L=LOGO.resize((600,round(LOGO.height*600/LOGO.width)),Image.NEAREST); im.alpha_composite(L,(80,250))
d=ImageDraw.Draw(im)
d.text((82,250+L.height+50),'official trailer',font=f(92),fill=CREAM)
d.line([(86,250+L.height+180),(266,250+L.height+180)],fill=CYAN,width=5)
d.text((82,250+L.height+205),'casino roguelike',font=f(48),fill=MUTE)
im.convert('RGB').save('cover_1920x1080.png'); im.convert('RGB').resize((1280,720),Image.LANCZOS).save('thumb_1280x720.png')
