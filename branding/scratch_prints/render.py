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
                pen.line(points, fill=accent, width=10, joint="curve")
                pen.line(points, fill=paper, width=4, joint="curve")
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

    def match_field(self, regions):
        # The route map, stage valance and strip of film run behind the same three foils.
        self.rect(0, .49, 1, .254, self.spot if self.style == "block" else self.ink)
        if self.style == "block":
            for y in (.556, .578):
                self.d.line([self.point(0, y+.045), self.point(.06, y+.045),
                             self.point(.087, y), self.point(.885, y), self.point(.92, y-.039),
                             self.point(1, y-.039)], self.paper, width=6)
            for x in (.045, .951):
                cx, cy = self.point(x, .610 if x < .5 else .527)
                self.d.ellipse((cx-12,cy-12,cx+12,cy+12),self.paper,self.ink,4)
        elif self.style == "tube":
            for i in range(19):
                x = i / 18
                self.d.line([self.point(x, .495), self.point(.5 + (x-.5)*1.65, .68)], self.spot, width=2)
            for x in (.055, .944):
                for y in (.541,.606,.671):
                    cx,cy=self.point(x,y)
                    self.d.ellipse((cx-7,cy-7,cx+7,cy+7),self.accent)
                    self.d.ellipse((cx-3,cy-3,cx+3,cy+3),self.paper)
        else:
            for i in range(36):
                x = i / 35
                for y in (.493,.72):
                    self.d.rounded_rectangle(self.box(x,y,.014,.017), radius=3, fill=self.paper)
        self.wells(regions)

    def prize_key(self, legend, sheet):
        self.rect(0,.745,1,.158,self.paper)
        self.rule(.747,self.ink,4)
        self.rule(.897,self.spot,2)
        width = sheet.width // 4
        for i, symbol in enumerate(("CLOVER", "BELL", "STAR", "2FER")):
            x = i / 4
            die = sheet.crop((width*i,0,width*(i+1),sheet.height))
            die.thumbnail(self.point(.086,.117),Image.Resampling.LANCZOS)
            self.im.paste(die,self.point(x+.017,.824-die.height/self.h*.5),die)
            self.text(x+.111,.785,symbol,.041,.122,self.ink)
            self.text(x+.108,.85,f"${legend[symbol]}",.080,.13,self.ink,serif=True)
            if i:
                self.d.line([self.point(x,.766),self.point(x,.879)],self.spot,width=3)

    def pump_board(self, definition, regions):
        # Faded service-bay ruling joins the nine inspection boxes.
        for row in range(3):
            y = .466 + row*.119
            self.d.line([self.point(.047,y),self.point(.685,y)],self.spot,width=3)
            self.rect(.037,y-.003,.019,.006,self.ink)
        for x in (.18,.38,.586):
            self.d.line([self.point(x,.413),self.point(x,.761)],self.spot,width=3)
        self.rect(0,.357,1,.049,self.ink)
        self.text(.035,.382,"THREE WINS IN A LINE",.032,.73,self.paper)
        self.text(.967,.382,"PIT BOARD",.023,.22,self.paper,"rm")
        # Pump housing surrounds the independent bonus well. Its hose stays outside the foil.
        self.d.rounded_rectangle(self.box(.699,.434,.252,.302),radius=22,fill=self.ink)
        self.d.rounded_rectangle(self.box(.716,.445,.218,.248),radius=12,fill=self.accent)
        self.text(.826,.476,"BONUS",.034,.18,self.ink,"mm",True)
        self.d.line([self.point(.949,.48),self.point(.978,.50),self.point(.978,.71),
                     self.point(.967,.724),self.point(.949,.71)],self.ink,width=8)
        self.rect(.726,.714,.199,.009,self.spot)
        self.wells(regions)
        bonus = next(row["payout"] for row in definition["prize_table"] if row.get("bonus"))
        self.text(.826,.671,f"GOLD  ${bonus}",.026,.191,self.ink,"mm")
        self.rect(0,.775,1,.125,self.ink)
        # A forecourt price board quotes the actual complete-line payouts from the definition.
        entries = sorted((r["line_count"],r["payout"]) for r in definition["prize_table"] if r["line_count"])
        for i,(count,amount) in enumerate(entries):
            x = (i+.5)/len(entries)
            self.text(x,.805,f"{count} LINE" if count==1 else f"{count} LINES",.023,.21,self.paper,"mm")
            self.text(x,.855,f"${amount}",.046,.22,self.paper,"mm",True)
            if i:
                self.d.line([self.point(i/len(entries),.793),self.point(i/len(entries),.88)],self.spot,3)

    def number_sign(self, mechanic, regions):
        self.rect(0,.352,1,.55,self.ink)
        # Marquee bulbs echo the ticket's header. Player amounts sit inside the numbered lenses.
        for i in range(23):
            x=.032+i*.0425
            for y in (.366,.683):
                cx,cy=self.point(x,y)
                self.d.ellipse((cx-3,cy-3,cx+3,cy+3),self.accent if i%2 else self.paper)
        self.d.rounded_rectangle(self.box(.047,.391,.224,.282), radius=23, outline=self.accent,width=5)
        self.d.rounded_rectangle(self.box(.289,.391,.658,.282), radius=23, outline=self.spot,width=5)
        for x, name, width in ((.156,"WINNING",.19),(.62,"YOUR NUMBERS",.37)):
            self.rect(x-width*.54,.378,width*1.08,.032,self.ink)
            self.text(x,.393,name,.024,width,self.paper,"mm")
        self.rect(0,.7,1,.043,self.accent)
        self.text(.5,.721,"MATCH EITHER WINNING NUMBER",.026,.90,self.ink,"mm")
        self.d.rounded_rectangle(self.box(.048,.751,.904,.124),radius=24,outline=self.accent,width=5)
        self.wells(regions, dark=True)
        self.text(.148,.811,"BONUS",.03,.176,self.paper,"mm",True)
        self.text(.708,.785,"REVEAL A 7",.023,.35,self.paper,"mm")
        self.text(.708,.835,f"${mechanic['bonus_prize']}",.047,.35,self.paper,"mm",True)
        self.text(.5,.889,"WINNING 7 PAYS ALL   /   YOUR 7 WINS ITS PRIZE",.017,.94,self.paper,"mm")

    def play(self, definition, regions, design):
        mechanic = definition["mechanic"]
        kind = mechanic["type"]
        if kind == "match_two_of_three":
            self.rect(0,.42,1,.071,self.ink)
            self.text(.034,.455,"SCRATCH THREE",.043,.31,self.paper)
            self.text(.966,.455,"MATCH ANY PAIR",.043,.38,self.paper,"rm")
            self.match_field(regions)
            source = (ART / "reveal_symbols" / design["reveal_sheet"]).read_text(encoding="utf-8")
            self.prize_key(mechanic["legend"], image_from_svg(source, 768))
        elif kind == "tic_tac_toe":
            self.pump_board(definition, regions)
        elif kind == "key_number_match":
            self.number_sign(mechanic, regions)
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
        paper.play(definition, plans["regions"][layout], design)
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
