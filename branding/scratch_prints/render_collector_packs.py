"""Build the Punchline carton lids, bundle sleeves, and two foil wrappers."""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path
from random import Random

from PIL import Image, ImageChops, ImageDraw

from collector_illustrations import DRAWS, illustration
from render import ART, ROOT, image_from_svg, read, title_art


@dataclass(frozen=True)
class Stock:
    ground: str
    ink: str
    paper: str
    spot: str
    accent: str
    metal: str
    tilt: float

    def figure_inks(self):
        return (self.paper, self.ink, self.spot, self.accent, self.metal)


INKS = {
    "roadside/blue": Stock("#152640", "#10182d", "#f5dcac", "#455b72", "#c54836", "#d3a764", -.067),
    "roadside/copper": Stock("#372321", "#251a1b", "#f3d9ad", "#704137", "#c1693c", "#e0ac66", .064),
    "roadside/ivory": Stock("#1b3430", "#122925", "#f2dfb4", "#6d957f", "#d3442d", "#dcb073", -.035),
    "roadside/original": Stock("#16413e", "#122828", "#f3e3bc", "#497a71", "#bd852d", "#dfb36e", .033),
    "neon/blue": Stock("#252242", "#16142f", "#faddb4", "#63bbad", "#d25085", "#ebaa6f", -.052),
    "neon/copper": Stock("#3a2344", "#231a33", "#fce1b6", "#87a794", "#ef6d3f", "#f5a66d", .042),
    "neon/ivory": Stock("#39234a", "#251831", "#f4e1c6", "#adce9f", "#d07ba9", "#d3a48f", .055),
    "neon/original": Stock("#292247", "#1c1634", "#f6deb4", "#8279a8", "#df5873", "#e3a06e", -.034),
    "sunday/blue": Stock("#1e3533", "#152524", "#efe3b9", "#719985", "#a35342", "#bdc18f", .050),
    "sunday/copper": Stock("#392b24", "#261e1b", "#f4e1b8", "#a39370", "#c24836", "#d5ad70", -.048),
    "sunday/ivory": Stock("#25392b", "#172922", "#f2e7bf", "#86a17c", "#a67653", "#c3c99e", .036),
    "sunday/original": Stock("#213540", "#162731", "#f1e0bd", "#889ca0", "#a45843", "#d5a47c", -.043),
}

# Print boundary on the original cutout. The silver clip and crimp teeth are
# outside it. The original alpha is put back verbatim by dress_cutout().
SURFACES = {
    "lid": ((704, 480), (0, 0, 704, 480)),
    "sleeve": ((640, 567), (6, 188, 634, 559)),
    "single": ((330, 592), (4, 37, 327, 561)),
    "inner": ((330, 592), (4, 37, 327, 561)),
}
ROAD_DEFAULT = {
    "lid": "carton_lid.webp", "sleeve": "bundle_sleeve.webp",
    "single": "ticket_pack.webp", "inner": "ticket_pack_inner.webp",
}
RESAMPLE = Image.Resampling.LANCZOS


def silk_stock(size, stock, seed):
    """Muted fibre and a narrow roller highlight come from the paper stock."""
    fill = Image.new("RGB", size, stock.ground)
    width, height = size
    shadow = Image.new("RGB", size, stock.ink)
    light = Image.new("RGB", size, stock.spot)
    dark_mask = Image.new("L", (width, 1))
    dark_mask.putdata([round(170 * abs(2*x/max(1,width-1)-1)**7) for x in range(width)])
    fill = Image.composite(shadow, fill, dark_mask.resize(size))
    light_mask = Image.new("L", (width, 1))
    light_mask.putdata([round(42 * max(0,1-abs(x/width-.13)/.096)**2) for x in range(width)])
    fill = Image.composite(light, fill, light_mask.resize(size))
    rng = Random(seed)
    texture = Image.new("L", size)
    texture.putdata(rng.choices((114, 121, 126, 128, 130, 136, 145), (1,4,12,20,12,4,1), k=width*height))
    return ImageChops.add(fill, Image.merge("RGB", (texture,texture,texture)), offset=-128)


class PrintFace:
    def __init__(self, key, surface, size, wordmark, product_mark):
        self.key, self.surface = key, surface
        self.family = key.split("/", 1)[0]
        self.stock = INKS[key]
        self.w, self.h = size
        self.printed = silk_stock(size, self.stock, f"{key}/{surface}")
        self.pen = ImageDraw.Draw(self.printed)
        self.wordmark = wordmark
        self.product_mark = product_mark

    def point(self, x, y):
        return (round(self.w*x), round(self.h*y))

    def line(self, points, fill, width=1):
        self.pen.line([self.point(*point) for point in points], fill=fill, width=width, joint="curve")

    def shape(self, points, fill, edge=None, weight=1):
        pixels = [self.point(*point) for point in points]
        self.pen.polygon(pixels, fill=fill)
        if edge:
            self.pen.line(pixels+[pixels[0]], fill=edge, width=weight, joint="curve")

    def circle_arc(self, x, y, width, height, start, end, ink, weight):
        first = self.point(x,y)
        last = self.point(x+width,y+height)
        self.pen.arc((*first,*last),start,end,fill=ink,width=weight)

    def paste(self, drawing, box):
        left, top, width, height = box
        posed = drawing.copy()
        posed.thumbnail(self.point(width,height), RESAMPLE)
        # The artwork hugs the fore-edge. Copy, seals and label space have
        # separate registration on every package profile.
        x,y = self.point(left, top)
        room_w,room_h = self.point(width,height)
        self.printed.paste(posed, (x+room_w-posed.width, y+(room_h-posed.height)//2), posed)

    def artwork(self):
        tilt = self.stock.tilt
        w = self.stock
        if self.surface == "lid":
            wedge = ((.52, .023),(.976,.033),(.981,.945),(.54,.958),
                     (.558+tilt,.812),(.472+tilt,.71),(.516+tilt,.45),(.456+tilt,.29))
            art_box = (.445,.061,.518,.829)
        elif self.surface == "sleeve":
            wedge = ((.508,.011),(.976,.014),(.981,.944),(.520,.958),
                     (.575+tilt,.783),(.485+tilt,.529),(.539+tilt,.351),(.483+tilt,.220))
            art_box = (.448,.007,.514,.908)
        elif self.surface == "inner":
            wedge = ((.10,.235),(.86,.219),(.974,.65),(.881,.733),
                     (.172,.708),(.037,.586),(.086,.379))
            art_box = (.085,.242,.848,.452)
        else:
            wedge = ((.16,.544),(.90,.546),(.968,.786),(.895,.934),
                     (.164,.943),(.045,.856),(.100,.664))
            art_box = (.069,.552,.857,.384)

        if self.family == "roadside":
            self.roadside_marks(wedge)
        elif self.family == "neon":
            self.neon_marks(art_box)
        else:
            self.sunday_marks(art_box)

        source = illustration(self.key, w.figure_inks())
        figure = image_from_svg(source, round(self.w*art_box[2]*1.40))
        figure = figure.crop(figure.getbbox())
        self.paste(figure,art_box)

    def roadside_marks(self, wedge):
        # Broken speed lines are printed into the plate behind its record,
        # instrument or car. Leave their cut ends in the stock.
        w = self.stock
        self.shape(wedge,w.ink,w.metal,2)
        a,b,c,d = wedge[:4]
        self.line(((a[0]+.034,a[1]+.014),(b[0]-.017,b[1]+.016),(b[0]-.011,b[1]+.101)),w.accent,3)
        self.line(((c[0]-.020,c[1]-.021),(d[0]+.023,d[1]-.025)),w.spot,2)
        x,y = wedge[0]
        for i in range(4):
            shift = i*.017
            self.line(((x+.037+shift,y+.06),(min(.94,x+.115+shift),y+.145)),
                      self.stock.spot,2)
        x,y = wedge[3]
        self.line(((x+.022,y-.035),(min(.94,x+.163),y-.074)),self.stock.accent,3)

    def neon_marks(self, box):
        # Loops of enamel sign tubing wrap the artwork on just one side.
        x,y,width,height = box
        w = self.stock
        self.shape(((x+.10,y+.05),(x+width+.04,y-.056),(1,y+height+.02),
                    (x+.025,y+height+.015),(x+.13,y+height*.66)),w.ink)
        self.circle_arc(x+.035,y+.004,width*.96,height*.91,188,318,w.spot,3)
        self.circle_arc(x+.068,y+.048,width*.90,height*.82,188,310,w.accent,2)
        self.circle_arc(x+.016,y+.011,width*1.08,height*.97,18,122,w.accent,4)
        self.circle_arc(x+.058,y+.034,width*.98,height*.88,20,118,w.paper,1)
        base = y+height*.91
        for i in range(3):
            offset = .017*i
            self.line(((x+.08+offset,base+.021),(x+.151+offset,base+.021),
                       (x+.174+offset,base-.010)),w.spot,2)

    def sunday_marks(self, box):
        # An exposed press sheet sits diagonally on the dark stock. Crop its
        # ruling irregularly so the plate still reads like a paper impression.
        x,y,width,height = box
        w = self.stock
        tip = y+.09+w.tilt
        leaf = ((x+.084,tip),(x+width*.84,y+.014),(x+width*.98,y+.073),
                (x+width+.027,y+height*.756),(x+width*.93,y+height*.93),
                (x+.087,y+height+.009),(x-.003,y+height*.852))
        self.shape(leaf,w.paper,w.metal,2)
        self.shape(((x+.017,y+height*.81),(x+width*.88,y+height*.70),
                    (x+width*.94,y+height*.81),(x+.067,y+height*.94)),w.metal)
        for i in range(10):
            start = x+.081+i*.025
            self.line(((start,tip+.071-i*.003),(start+.045,tip+.099-i*.003)),w.spot)
        self.line(((x+.045,y+height*.855),(x+width*.68,y+height*.76)),w.ink,2)

    def outline(self):
        w = self.stock
        self.line(((.019,.112),(.019,.043),(.104,.043)),w.metal,2)
        self.line(((.894,.966),(.979,.966),(.979,.902)),w.metal,2)
        if self.family == "sunday":
            self.line(((.034,.06),(.034,.033),(.137,.033)),w.spot)
        else:
            for y in (.168, .203):
                self.line(((.020,y),(.045,y-.016)),w.accent,2)

    def lettering(self):
        if self.surface == "lid":
            bounds = (.078,.105,.355,.282)
            count_x,count_y = .070,.865
            count_text = "4 PACKS"
        elif self.surface == "sleeve":
            bounds = (.072,.150,.344,.310)
            count_x,count_y = .064,.836
            count_text = "2 PACKS"
        else:
            bounds = (.091,.076,.819,.149 if self.surface == "inner" else .246)
            count_x,count_y = .130,.390 if self.surface == "single" else .861
            count_text = "2 TICKETS"
        mark = self.wordmark.copy()
        mark.thumbnail(self.point(bounds[2],bounds[3]),RESAMPLE)
        x,y = self.point(bounds[0],bounds[1])
        self.printed.paste(mark,(x,y),mark)
        self.line(((count_x,count_y-.020),(count_x+.204,count_y-.020)),self.stock.metal,2)
        wide = self.surface in {"lid","sleeve"}
        count = title_art(count_text,"block",self.point(.189 if wide else .327,.059 if wide else .045),
                          (self.stock.paper,self.stock.paper,self.stock.metal,self.stock.accent))
        self.printed.paste(count,self.point(count_x,count_y),count)
        if self.surface in {"lid","sleeve"}:
            seal = self.product_mark.copy()
            seal.thumbnail(self.point(.048,.057),RESAMPLE)
            self.printed.paste(seal,self.point(.361,.866),seal)

    def render(self):
        self.artwork()
        self.outline()
        self.lettering()
        return self.printed


def output_path(key, surface):
    series, variant = key.split("/", 1)
    if key == "roadside/blue":
        return ART / ROAD_DEFAULT[surface]
    return ART / "sets" / series / variant / (surface + ".webp")


def dress_cutout(original, ink, bounds):
    """Reprint only the body. Keep the tooling alpha, hardware, and crimps."""
    x0,y0,x1,y1 = bounds
    assert ink.size == (x1-x0,y1-y0)
    alpha = original.getchannel("A")
    result = original.copy()
    result.paste(ink,(x0,y0))
    result.putalpha(alpha)
    return result


def print_stock(keys, surfaces, output=None):
    sets = read(ROOT/"data/games/scratch_print_catalog.json")["sets"]
    counter = image_from_svg((ART/"counter_mark.svg").read_text(encoding="utf8"),200)
    for key in keys:
        series = key.split("/",1)[0]
        logo_source = (ROOT/"branding"/sets[series]["wordmark"]).read_text(encoding="utf8")
        logo = image_from_svg(logo_source,800)
        logo = logo.crop(logo.getbbox())
        for surface in surfaces:
            native_size, bounds = SURFACES[surface]
            source = output_path(key,surface)
            x0,y0,x1,y1 = bounds
            printed = PrintFace(key,surface,(x1-x0,y1-y0),logo,counter).render()
            if surface != "lid":
                with Image.open(source) as prior:
                    if prior.size != native_size:
                        raise ValueError(f"Unexpected chassis size for {source}")
                    printed = dress_cutout(prior.convert("RGBA"),printed,bounds)
            target = source if output is None else output / source.relative_to(ART)
            target.parent.mkdir(parents=True,exist_ok=True)
            printed.save(target,"WEBP",lossless=True,method=5)
            print(f"{key} {surface}: {native_size[0]} x {native_size[1]}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("issues", nargs="*", metavar="set/variant")
    parser.add_argument("--surface", choices=tuple(SURFACES), action="append")
    parser.add_argument("--output-dir",type=Path)
    args = parser.parse_args()
    unknown = set(args.issues) - DRAWS.keys()
    if unknown:
        parser.error("Unknown wrapper issues: " + ", ".join(sorted(unknown)))
    print_stock(args.issues or DRAWS,args.surface or SURFACES,args.output_dir)
