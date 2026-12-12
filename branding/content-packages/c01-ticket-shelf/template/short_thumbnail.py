# cycle 01 short thumbnail, 1080x1920 (key content kept in the centre 1080x1350 so feed crops keep it)
import sys; sys.argv=[sys.argv[0],'/tmp/x','/tmp/x',__import__('os').path.dirname(__file__)+'/plan_c01.json']
sys.path.insert(0,__import__('os').path.dirname(__file__))
exec(open(__import__('os').path.dirname(__file__)+'/design_c01.py').read().split('# ---- horizontal')[0])
W,H=1080,1920
im=grad(W,H); d=ImageDraw.Draw(im)
L=logo(820); im.alpha_composite(L,((W-820)//2,250))
y=250+L.height+60; ctext(d,y,'the ticket shelf',96,CREAM,W)
d.line([(W/2-110,y+138),(W/2+110,y+138)],fill=CYAN,width=5)
ctext(d,y+165,'collect, scratch and trade tickets',44,MUTE,W)
im.alpha_composite(cluster(1110,763),(-15,y+300))
im.convert('RGB').save('/mnt/project-files/beat-the-house-content/cycles/c01-ticket-shelf/youtube/c01_youtube_short_thumbnail_1080x1920.png')
