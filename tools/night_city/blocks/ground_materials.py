"""Pixel materials shared by the surveyed ground atlas and raised or instanced lots."""
import numpy as np
from PIL import Image, ImageDraw

# A repeat covers 16 survey units. All sheets use the same physical texel pitch.
REPEAT = 16
KINDS = ('Asphalt', 'Concrete', 'Setts', 'Deck boards', 'Turf', 'Ballast', 'Sand', 'Bay water')
WALK = {'loop':'Concrete', 'lantern':'Setts', 'malt':'Setts', 'quay':'Deck boards',
        'iron':'Concrete', 'stoop':'Setts'}


def tile(kind):
    side = 128
    rng = np.random.default_rng(918 + KINDS.index(kind))
    y, x = np.indices((side, side))
    grain = rng.normal(0, 5 if kind != 'Ballast' else 11, (side, side))
    # Periodic broad weathering keeps the two ends of a tile continuous.
    weather = 4*np.sin((x+2*y)*np.pi/64) + 3*np.cos((2*x-y)*np.pi/64)
    image = Image.fromarray(np.uint8(np.clip(226 + grain + weather, 145, 253)))
    draw = ImageDraw.Draw(image)
    if kind == 'Asphalt':
        draw.line([(9,44),(16,44),(19,42),(32,43),(36,46),(43,46)], fill=194)
        draw.line([(26,43),(28,39),(28,36)], fill=201)
        draw.line([(78,94),(78,86),(94,86)], fill=204)
    elif kind in ('Concrete', 'Setts', 'Deck boards'):
        # Integral course sizes keep the running bonds and planks seamless.
        w, h = {'Concrete':(32,32), 'Setts':(16,8), 'Deck boards':(64,4)}[kind]
        for row in range(side//h):
            offset = (row % 2)*w//2
            for left in range(-offset, side, w):
                top = row*h
                tone = int(rng.integers(182, 204))
                draw.line((left,top,left+w-1,top), fill=tone)
                draw.line((left,top,left,top+h-1), fill=tone)
                if kind == 'Setts':
                    draw.line((left+2,top+1,left+w-3,top+1), fill=241)
                elif kind == 'Deck boards':
                    draw.line((left+4,top+2,left+int(rng.integers(9,38)),top+2), fill=213)
                    draw.point((left+2,top+1),fill=174)
        if kind == 'Concrete':
            draw.line([(31,25),(27,22),(26,18),(23,17)], fill=202)
    else:
        for _ in range({'Turf':760,'Ballast':1300,'Sand':260,'Bay water':170}[kind]):
            px, py = (int(v) for v in rng.integers(side, size=2))
            tone = int(rng.choice([186,199,237,249]))
            if kind == 'Turf':
                draw.line((px,py,px+1,py-2),fill=tone)
            elif kind == 'Ballast':
                draw.polygon([(px,py),(px+2,py-1),(px+3,py+1),(px+1,py+2)],fill=tone)
            elif kind == 'Sand':
                draw.line((px,py,px+int(rng.integers(2,7)),py-1),fill=tone)
            else:
                draw.line((px,py,px+int(rng.integers(3,12)),py),fill=tone)
    return image


def texture_survey(image, classes, bounds, pixels_per_unit):
    """Multiply paint by local surface grain, keeping markings and contact shadows."""
    base = np.array(image.crop(bounds))
    labels = np.asarray(classes.crop(bounds))
    repeat_px = REPEAT*pixels_per_unit
    xx = np.arange(bounds[0], bounds[2]) % repeat_px
    yy = np.arange(bounds[1], bounds[3]) % repeat_px
    for index, kind in enumerate(KINDS):
        area = labels == index
        if not area.any():
            continue
        sample = tile(kind).resize((repeat_px,repeat_px),Image.Resampling.BOX)
        tone = np.asarray(sample)[np.ix_(yy,xx)][area].astype(np.float32) / 225
        base[area] = np.clip(base[area] * tone[:,None], 0, 255)
    return Image.fromarray(base)
