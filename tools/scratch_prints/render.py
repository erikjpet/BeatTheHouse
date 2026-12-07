"""Compose scratch-ticket print plates from editable stock, ink drawings and game dies.

Requires Pillow and resvg-py. Run from any directory; pass stable print IDs to
rebuild individual plates, or omit them to print the whole catalog.
"""
import argparse
import io
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
import resvg_py


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ART = ROOT / "assets/art/scratch_tickets"
SERIF = ROOT / "assets/fonts/young_serif/YoungSerif-Regular.ttf"
MOTIF_INKS = ("#f3dfb8", "#182c29", "#738c71", "#dc5534")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def utility(size):
    return ImageFont.load_default(size=max(1, round(size)))


def image_from_svg(source, width):
    data = resvg_py.svg_to_bytes(svg_string=source, width=width, skip_system_fonts=True)
    return Image.open(io.BytesIO(data)).convert("RGBA")


def fitted_text(draw, x, y, text, height, width, color, family=None, anchor="lm"):
    def font(sz):
        return ImageFont.truetype(str(family), sz) if family else utility(sz)
    face = font(max(1, round(height)))
    if face.getlength(text) > width:
        face = font(max(1, math.floor(height * width / face.getlength(text))))
    draw.text((x, y), text, font=face, fill=color, anchor=anchor)


def title_art(title, style, size, inks):
    paper, ink, spot, accent = inks
    width, height = size
    layer = Image.new("RGBA", size)
    draw = ImageDraw.Draw(layer)
    if style == "serif" or any(c not in GLYPHS and c != " " for c in title.upper()):
        font = ImageFont.truetype(str(SERIF), height)
        bbox = font.getbbox(title)
        shape = Image.new("RGBA", (bbox[2]-bbox[0]+4, bbox[3]-bbox[1]+4))
        ImageDraw.Draw(shape).text((2-bbox[0],2-bbox[1]),title,font=font,fill=ink)
        shape = shape.resize((width-4,height-8), Image.Resampling.LANCZOS)
        layer.alpha_composite(shape,(2,4))
        return layer
    # The two alphabets share the punch positions. Roadside is a slanted solid
    # stamp; the club signs use a separate backing stroke and an ivory tube.
    letters = title.upper()
    native = Image.new("RGBA", (len(letters) * 100 + 30, 120))
    pen = ImageDraw.Draw(native)
    xpos = 7
    for char in letters:
        if char == " ":
            xpos += 29
            continue
        for stroke in GLYPHS[char].split(" / "):
            points = []
            for pair in stroke.split():
                a, b = map(int, pair)
                shear = (8 - b) * (2.2 if style == "block" else 0.8)
                points.append((xpos + a * 10 + shear, 12 + b * 10))
            if style == "block":
                pen.line([(x + 3, y + 5) for x, y in points], fill=accent, width=16, joint="curve")
                pen.line(points, fill=ink, width=15, joint="curve")
            else:
                pen.line(points, fill=ink, width=16, joint="curve")
                pen.line(points, fill=accent, width=7, joint="curve")
                pen.line(points, fill=paper, width=2, joint="curve")
        xpos += 97
    box = native.getbbox()
    if box:
        shape = native.crop(box).resize((width - 4, height - 8), Image.Resampling.LANCZOS)
        layer.alpha_composite(shape, (2, 4))
    return layer


class Ticket:
    def __init__(self, size, profile):
        self.w, self.h = size
        self.style = profile["lettering"]
        self.paper, self.ink, self.spot, self.accent = profile["inks"]
        self.im = Image.new("RGB", size, self.paper)
        self.d = ImageDraw.Draw(self.im)

    def point(self, x, y):
        return round(x * self.w), round(y * self.h)

    def box(self, x, y, w, h):
        return (*self.point(x, y), *self.point(x + w, y + h))

    def rect(self, x, y, w, h, fill):
        self.d.rectangle(self.box(x, y, w, h), fill)

    def rule(self, y, color, weight=2):
        self.d.line([self.point(0, y), self.point(1, y)], fill=color, width=weight)

    def text(self, x, y, text, height, width, color, anchor="lm", serif=False):
        fitted_text(self.d, *self.point(x, y), text, height * self.h,
                    width * self.w, color, SERIF if serif else None, anchor)

    def illustration(self, file, rect, inks):
        source = file.read_text(encoding="utf-8")
        for index, old in enumerate(MOTIF_INKS):
            source = source.replace(old, f"PRINT_INK_{index}")
        for index, color in enumerate(inks):
            source = source.replace(f"PRINT_INK_{index}", color)
        x, y, w, h = rect
        image = image_from_svg(source, round(w * self.w))
        image = image.crop(image.getbbox())
        image.thumbnail(self.point(w, h * .98), Image.Resampling.LANCZOS)
        self.im.paste(image, self.point(x + (w - image.width / self.w) * .5,
                                        y + (h - image.height / self.h) * .5), image)

    def perforation(self, y):
        for x in range(0, self.w, 16):
            self.d.line((x, round(self.h * y), x + 8, round(self.h * y)), fill=self.ink, width=2)

    def header(self, profile, price, top, wide):
        h = .115 if wide else .084
        self.rect(0, 0, 1, h, self.ink)
        self.rect(0, 0, .112 if wide else .17, h, self.accent)
        self.text(.055 if wide else .085, h * .49, f"${price}", h * .8, .09 if wide else .14,
                  self.ink, "mm", True)
        mast_x = .129 if wide else .195
        if profile.get("wordmark"):
            source = (ROOT / "branding" / profile["wordmark"]).read_text(encoding="utf-8")
            logo = image_from_svg(source, round(self.w * .29))
            logo.thumbnail(self.point(.20 if wide else .26, h * .85), Image.Resampling.LANCZOS)
            self.im.paste(logo, (round(self.w * mast_x), round((self.h * h - logo.height) / 2)), logo)
        else:
            self.text(mast_x,h*.5,profile["name"],h*.54,.32,self.paper)
        self.text(.965, h * .49, f"TOP PRIZE  ${top:,}", h * .48, .37, self.paper, "rm")
        self.rule(h, self.spot, 3)

    def hero(self, profile, design, wide):
        start, end = (.118, .419) if wide else (.086, .352)
        # The illustration has its own ink bed and a ticket-specific caption.
        # On wide stock, the title and the object meet at one angled cut.
        edge = .55 if wide else .51
        if self.style == "tube":
            self.rect(0,start,1,end-start,self.ink)
        self.d.polygon([self.point(edge, start), self.point(1, start), self.point(1, end),
                        self.point(edge - .052, end)], fill=self.spot if self.style == "block" else self.accent)
        # Screen the image bed in a pattern cut for each printing process.
        for row in range(12):
            y = start + (end-start) * row / 12
            for col in range(21):
                x = edge + .021 + col * .025
                if x > 1: break
                radius = 1 + int(2 * ((row + col) % 5 == 0))
                if self.style == "serif":
                    self.d.line([self.point(x,y),self.point(x+.008,y-.012)],self.ink,width=1)
                else:
                    cx,cy=self.point(x,y)
                    self.d.ellipse((cx-radius,cy-radius,cx+radius,cy+radius),self.ink)
        for index in range(3):
            x = edge - .02 - .011 * index
            self.d.line([self.point(x, start), self.point(x - .052, end)], self.accent, width=3)
        self.illustration(HERE / "motifs" / (design["motif"] + ".svg"),
                          (edge - .07, start, 1.06-edge, end-start), profile["inks"])
        if wide:
            self.text(.033, .154, design["caption"], .035, .45, self.paper if self.style=="tube" else self.ink)
            heading = title_art(design["name"], profile["lettering"], self.point(.445, .174), profile["inks"])
            self.im.paste(heading, self.point(.03, .202), heading)
        else:
            self.text(.032, .114, design["caption"], .021, .46, self.paper if self.style=="tube" else self.ink)
            lines = design.get("lines") or design["name"].rsplit(" ", 1)
            line_height = .16 / len(lines)
            for i, line in enumerate(lines):
                heading = title_art(line, profile["lettering"], self.point(.415, line_height), profile["inks"])
                self.im.paste(heading, self.point(.033, .15 + i * line_height), heading)

    def wells(self, regions, dark=False):
        for region in regions:
            shape = self.d.ellipse if region.get("shape") == "ellipse" else self.d.rectangle
            a, b, c, d = self.box(*region["art_rect"])
            for grow, color in ((9,self.ink),(5,self.spot),(2,self.ink),(0,self.ink if dark else self.paper)):
                shape((a-grow, b-grow, c+grow, d+grow), fill=color)

    def security_field(self, upper, lower):
        # Broken transfer stripes, stage-light fans and the press rosette share
        # a die envelope. The coating covers the overprint within each well.
        height = lower - upper
        reverse = self.style == "tube"
        self.rect(0,upper,1,height,self.ink if reverse else self.paper)
        field_ink = self.spot
        if self.style == "block":
            for line in range(4):
                y = upper + height*(.28 + .105*line)
                self.d.line([self.point(-.1,y+height*.3),self.point(.20,y),
                             self.point(.62,y),self.point(.78,y-height*.21),self.point(1.01,y-height*.21)],
                            fill=field_ink,width=3)
            for x in (.038,.959):
                for i in range(7):
                    y=upper+height*(i+1)/8
                    self.d.rectangle(self.box(x,y,.014,.0026),self.ink)
        elif reverse:
            for i in range(29):
                self.d.line([self.point(.5,lower+.07),self.point((i-5)/18,upper)],field_ink,width=1)
            self.rect(0,lower,1,.074,self.paper)
        else:
            for row in range(12):
                pts=[]
                for i in range(280):
                    x=i/279
                    y=upper+height*(.16+row*.062+.115*math.sin(x*math.tau*5+row*.32))
                    pts.append(self.point(x,y))
                self.d.line(pts,field_ink,width=2)

    def play(self, definition, regions):
        mechanic = definition["mechanic"]
        kind = mechanic["type"]
        if kind == "match_two_of_three":
            self.security_field(.485,.745)
            self.rect(0, .42, 1, .071, self.ink)
            self.text(.034, .455, "SCRATCH THREE", .043, .31, self.paper)
            self.text(.966, .455, "MATCH ANY PAIR", .043, .38, self.paper, "rm")
            self.rule(.49,self.accent,3)
            self.wells(regions)
            self.rect(0,.747,1,.154,self.paper)
            self.rule(.746, self.spot)
            for i,(symbol,amount) in enumerate(mechanic["legend"].items()):
                center = (i + .5) / 4
                self.text(center, .785, symbol, .035, .20, self.ink, "mm")
                self.text(center, .844, f"${amount}", .07, .20, self.ink, "mm", True)
                if i: self.d.line([self.point(i/4,.776),self.point(i/4,.866)],self.spot,width=2)
        elif kind == "tic_tac_toe":
            self.security_field(.404,.773)
            self.rect(0,.358,1,.049,self.ink)
            self.text(.036,.382,"COMPLETE A WIN LINE",.031,.89,self.paper)
            self.text(.829,.473,"BONUS",.037,.21,self.ink,"mm",True)
            self.wells(regions)
            bonus = next(row["payout"] for row in definition["prize_table"] if row.get("bonus"))
            self.rule(.776,self.spot)
            self.text(.5,.811,"LINE PRIZES ADD TOGETHER",.026,.90,self.ink,"mm")
            self.text(.5,.858,f"Gold in bonus pays ${bonus}",.042,.89,self.ink,"mm",True)
        elif kind == "key_number_match":
            self.security_field(.406,.69)
            self.rect(0,.358,1,.055,self.ink)
            self.text(.153,.386,"WINNING",.026,.235,self.paper,"mm")
            self.text(.625,.386,"YOUR NUMBERS",.03,.58,self.paper,"mm")
            self.wells(regions)
            self.rule(.692,self.spot)
            self.text(.5,.716,"MATCH EITHER WINNING NUMBER",.026,.91,self.ink,"mm")
            self.text(.136,.815,"BONUS",.032,.20,self.ink,"mm",True)
            self.text(.723,.796,"BONUS 7",.023,.41,self.ink,"mm")
            self.text(.723,.835,f"Wins ${mechanic['bonus_prize']}",.040,.41,self.ink,"mm",True)
            self.text(.5,.888,"WINNING 7 PAYS ALL   /   YOUR 7 WINS ITS PRIZE",.019,.94,self.ink,"mm")
        else:
            raise ValueError(f"Register an information layout for {kind}")

    def stub(self, design, wide):
        self.perforation(.915)
        self.text(.032,.955,"FORM  " + design["form"],.040 if wide else .023,.235,self.ink)
        self.text(.797,.955,"CLAIM",.036 if wide else .022,.15,self.ink,"rm")
        # The live validation stamp occupies the middle. The shared B/H die
        # occupies the right corner on both this stock and the machine originals.


def render(catalog, selected, output_dir):
    definitions = {d["id"]:d for d in read(ROOT / "data/games/scratch_tickets.json")}
    plans = read(ROOT / "data/games/scratch_ticket_regions.json")
    for key in selected:
        design = catalog["prints"][key]
        matches = [p for p in catalog["sets"].values() if key in p["titles"]]
        if len(matches) != 1:
            raise ValueError(f"{key} must belong to one set")
        profile = matches[0]
        layout = design["layout"]
        definition = definitions[layout]
        size = plans["source_art"][layout]
        paper = Ticket((size["w"], size["h"]), profile)
        wide = paper.w > paper.h
        paper.header(profile, definition["price"], max(r["payout"] for r in definition["prize_table"]), wide)
        paper.hero(profile, design, wide)
        paper.play(definition, plans["regions"][layout])
        paper.stub(design, wide)
        output = output_dir / (key + ".webp")
        paper.im.save(output, "WEBP", lossless=True, method=6)
        print(output)


GLYPHS = read(HERE / "lettering.json")
if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ids", nargs="*")
    parser.add_argument("--catalog", type=Path, default=ROOT / "data/games/scratch_print_catalog.json")
    parser.add_argument("--output-dir", type=Path, default=ART / "layers")
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    catalog = read(args.catalog)
    render(catalog, args.ids or catalog["prints"], args.output_dir)
