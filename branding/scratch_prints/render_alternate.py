"""Print the twelve Alternate plates with the existing Punchline press."""

import argparse
from pathlib import Path

from PIL import Image

from alternate_illustrations import drawing
from render import ART, ROOT, SERIF, Ticket, fitted_text, image_from_svg, read, title_art


# Paper and key ink belong to the set. Each ticket gets its own two spot inks.
PRINTS = {
    "two_fer": (("2-FER",), "Diner counter", "#83a099", "#c34f36"),
    "lucky_7s": (("LUCKY", "7S"), "Route marker", "#d4b572", "#b54d3e"),
    "mile_marker": (("MILE MARKER",), "Trip counter", "#798e74", "#c8613f"),
    "pit_stop_gold": (("PIT STOP", "GOLD"), "Service bay", "#a2a578", "#c98932"),
    "tic_tac_gold": (("TIC TAC", "GOLD"), "Marquee board", "#6d8e88", "#dfa65f"),
    "high_roller_holdem": (("HIGH ROLLER", "HOLD’EM"), "Poker room", "#79a494", "#dc7e82"),
    "neon_sevens": (("NEON", "SEVENS"), "Glass number", "#77b7b8", "#db7ca7"),
    "last_call": (("LAST CALL",), "Bar clock", "#8fb0a4", "#e5817b"),
    "crossword_corner": (("Crossword Corner",), "Puzzles", "#a2ada1", "#a94833"),
    "bonus_bingo": (("Bonus Bingo",), "Sunday games", "#a8ac86", "#ab593f"),
    "golden_vault": (("The Golden", "Vault"), "Prize desk", "#b4a081", "#a35732"),
    "double_feature": (("Double Feature",), "Show times", "#a2ada8", "#a64933"),
}
RESAMPLE = Image.Resampling.LANCZOS


class AlternatePlate(Ticket):
    def __init__(self, key, profile, design, game, plans):
        self.key = key
        self.layout = game["id"]
        dimensions = plans["source_art"][self.layout]
        super().__init__((dimensions["w"], dimensions["h"]), profile)
        self.profile = profile
        self.game = game
        self.die = design.get("reveal_sheet")
        self.rules = game["mechanic"]
        self.regions = plans["regions"][self.layout]
        self.wide = self.w > self.h
        self.dark = self.style == "tube"
        self.lines, self.caption, self.trim, self.accent = PRINTS[key]
        self.field_ink = self.paper if self.dark else self.ink
        self.weight = round(min(self.w, self.h)*.003)

    def text(self, x, y, value, height, width, color, anchor="mm", family=None):
        fitted_text(self.d, *self.point(x,y), value, height*self.h, width*self.w, color, family, anchor)

    def rule(self, x, y, end, color, weight=1):
        self.line(((x,y),(end,y)), color, weight)

    def line(self, points, color, weight=1):
        self.d.line([self.point(x,y) for x,y in points], fill=color, width=self.weight*weight, joint="curve")

    def polygon(self, points, color):
        self.d.polygon([self.point(x,y) for x,y in points], fill=color)

    def dot(self, x, y, radius, color, outline=None):
        a,b = self.point(x,y)
        size = self.weight*radius
        self.d.ellipse((a-size,b-size,a+size,b+size), fill=color, outline=outline, width=self.weight)

    def field_box(self, x1, y1, x2, y2):
        bounds = (*self.point(x1,y1),*self.point(x2,y2))
        if self.dark:
            self.d.rounded_rectangle(bounds, radius=self.weight*4, outline=self.trim, width=self.weight)
        else:
            self.d.rectangle(bounds, outline=self.trim, width=self.weight)

    def masthead(self):
        h = .092 if self.wide else .081
        price_end = .108 if self.wide else .163
        self.rect(0,0,1,h,self.ink)
        self.rect(0,0,price_end,h,self.accent)
        price = self.game["price"]
        top = max(row["payout"] for row in self.game["prize_table"])
        self.text(price_end*.5,h*.5,"$%d" % price,h*.72,price_end*.89,self.ink,family=SERIF)
        mark = ROOT / "branding" / self.profile["wordmark"]
        logo = image_from_svg(mark.read_text(encoding="utf8"), round(self.w*.22))
        logo = logo.crop(logo.getbbox())
        logo.thumbnail(self.point(.21,h*.78), RESAMPLE)
        self.im.paste(logo,(round(self.w*(price_end+.022)),(round(self.h*h)-logo.height)//2),logo)
        self.text(.961,h*.49,"Top prize  $"+f"{top:,}",h*.44,.42,self.paper,"rm")
        self.rule(0,h,1,self.trim)

    def roadside(self, end):
        if self.key == "two_fer":
            self.polygon(((0,.094),(.49,.094),(.435,end),(0,end)), self.trim)
            for i in range(3):
                x = .438 + i*.01
                self.line(((x+.055,.095),(x,end)), self.accent)
            for index in range(17):
                x = .024 + index*.024
                self.rect(x, .102 + index%2*.011, .019, .009, self.ink)
        else:
            self.polygon(((.60,.094),(1,.094),(1,end),(.54,end)), self.trim)
            for i in range(3):
                x = .56 + i*.01
                self.line(((x+.054,.095),(x,end)), self.accent)
        self.rule(0,end,1,self.ink,2)
        for x in (.017,.983):
            self.line(((x,end+.013),(x,.89)),self.trim)
            for y in (.469,.574,.679,.785):
                if y > end and self.layout != "two_fer":
                    self.dot(x,y,2,self.ink)

    def neon(self, end):
        self.rect(0,.084,1,.823,self.ink)
        frames = {
            "tic_tac_gold": ((.63,.106),(.946,.106),(.973,.125),(.973,end-.015),(.55,end-.015)),
            "high_roller_holdem": ((.579,.110),(.529,end-.045),(.597,end-.017),(.974,end-.017)),
            "neon_sevens": ((.613,.101),(.546,end-.022),(.569,end-.01),(.973,end-.01),(.973,.109)),
            "last_call": ((.982,.120),(.982,end-.033),(.937,end-.01),(.601,end-.01)),
        }
        for offset,color in ((0,self.trim),(.009,self.accent)):
            self.line([(x-offset,y-offset*.55) for x,y in frames[self.key]], color)
        for x in (.023,.977):
            self.line(((x,end+.014),(x,.882)),self.trim)
            for y in (.422,.538,.655,.772,.882):
                if y > end+.016:
                    self.dot(x,y,2,self.accent,self.ink)
        self.rule(.035,end,.965,self.trim)

    def sunday(self, end):
        self.line(((.565,.104),(.565,end-.012)),self.trim)
        self.rule(.032,end,.968,self.ink,2)
        self.rule(.032,end+.008,.968,self.accent)
        self.rule(.583,.102,.968,self.trim)
        for x in (.025,.975):
            self.line(((x,end+.018),(x,.888)),self.trim)
        for y in (.81,.87):
            self.rule(.032,y,.039,self.accent)
            self.rule(.961,y,.968,self.accent)

    def hero(self):
        end = {"two_fer":.425,"bonus_bingo":.226,"crossword_corner":.285,
               "high_roller_holdem":.286}.get(self.layout,.352)
        stocks = {"block":self.roadside,"tube":self.neon,"serif":self.sunday}
        stocks[self.style](end)
        left = .531 if self.key == "two_fer" else .044
        shallow = self.layout in {"crossword_corner","bonus_bingo"}
        y_caption = .114 if shallow else (.123 if self.wide else .113)
        self.text(left,y_caption,self.caption,.029 if self.wide else .023,.45,self.field_ink,"lm")
        title_top = y_caption + (.029 if shallow else (.044 if self.wide else .026))
        step = (end-.022-title_top)/len(self.lines)
        for i,line in enumerate(self.lines):
            y = title_top+i*step
            if self.style == "serif":
                scale = 1.39 if shallow else .94
                self.text(left,y+step*.50,line,step*scale,.521,self.ink,"lm",SERIF)
            else:
                limit = .351 if self.key == "two_fer" else min(.49,len(line)*step*.60)
                title = title_art(line,self.style,self.point(limit,step*.76),
                                  (self.paper,self.ink,self.trim,self.accent))
                self.im.paste(title,self.point(left,y+step*.08),title)
        source = drawing(self.key,(self.paper,self.ink,self.trim,self.accent))
        fig = image_from_svg(source,round(self.w*.402))
        fig = fig.crop(fig.getbbox())
        art_left = .033 if self.key == "two_fer" else .568
        art_width = .398
        art_top = .108 if self.wide else .096
        art_height = end-.018-art_top
        fig.thumbnail(self.point(art_width,art_height),RESAMPLE)
        origin = self.point(art_left+(art_width-fig.width/self.w)*.5,
                            art_top+(art_height-fig.height/self.h)*.5)
        self.im.paste(fig,origin,fig)

    def pair_bed(self):
        if self.key == "two_fer":
            self.rect(0,.495,1,.239,self.trim)
            for y in (.516,.714):
                self.rule(.021,y,.979,self.paper)
                for i in range(31):
                    x = .023+i*.031
                    self.rect(x,y+(i%2)*.011,.025,.010,self.ink)
            for x in (.067,.358,.639):
                self.line(((x,.569),(x,.653),(x+.014,.653)),self.paper)
        elif self.style == "block":
            self.rect(0,.495,1,.239,self.trim)
            route = ((0,.66),(.064,.66),(.101,.588),(.488,.588),(.526,.639),(.937,.639),(1,.58))
            for offset,color in ((0,self.paper),(.013,self.ink)):
                self.line([(x,y+offset) for x,y in route],color)
            for x,y in (route[1],route[-2]):
                self.dot(x,y,4,self.paper,self.ink)
        elif self.style == "tube":
            for y in (.551,.608,.665):
                self.rule(.037,y,.963,self.trim)
                for x in (.054,.946):
                    self.dot(x,y,3,self.accent,self.paper)
        else:
            self.rect(.027,.490,.946,.246,self.ink)
            for i in range(31):
                x = .036 + i*.0304
                for y in (.500,.716):
                    self.rect(x,y,.012,.012,self.paper)

    def label(self, x, y, value, width=.84, size=.025):
        self.text(x,y,value,size,width,self.field_ink)

    def registered(self, skip=()):
        # The game data specifies the same art bounds for the foil and reveal.
        for region in self.regions:
            section = region["section_id"]
            if section in skip:
                continue
            a,b,c,d = self.box(*region["art_rect"])
            shape = self.d.ellipse if region.get("shape") == "ellipse" else self.d.rectangle
            on_dark = self.key in {"neon_sevens","tic_tac_gold","golden_vault"} or (
                self.key == "high_roller_holdem" and section == "wild")
            t = self.weight
            edge = self.trim if self.dark else self.ink
            shape((a-2*t,b-2*t,c+2*t,d+2*t),fill=edge)
            shape((a-t,b-t,c+t,d+t),fill=self.accent if self.dark else self.trim)
            shape((a,b,c,d),fill=self.ink if on_dark else self.paper)
            if section == "your_numbers" and self.dark:
                y = round(b+(d-b)*region["content_split"][3])
                self.d.line(((a+(c-a)*.23,y),(a+(c-a)*.77,y)),fill=self.trim,width=2)

    def pair_game(self):
        self.text(.043,.459,"Scratch three",.038,.33,self.field_ink,"lm")
        self.text(.957,.459,"Match any pair",.038,.33,self.field_ink,"rm")
        self.pair_bed()
        self.registered()
        self.rule(.040,.766,.96,self.trim)
        legend = self.rules["legend"]
        symbol_keys = list(legend)
        if self.die:
            sheet = image_from_svg((ART/"reveal_symbols"/self.die).read_text(encoding="utf8"),768)
            width = sheet.width//4
            dies = [sheet.crop((n*width,0,(n+1)*width,sheet.height)) for n in range(4)]
        else:
            dies = [Image.open(ART/"reveal_symbols"/f"pro_{symbol}.png").convert("RGBA") for symbol in ("clover","bell","star","twofer")]
        for i, (symbol, mark) in enumerate(zip(symbol_keys,dies)):
            x = .07+i*.215
            mark.thumbnail(self.point(.065,.09),RESAMPLE)
            corner = self.point(x+.019,.827)
            self.im.paste(mark,(corner[0],corner[1]-mark.height//2),mark)
            self.text(x+.086,.827,f"${legend[symbol]}",.051,.106,self.field_ink,"lm",SERIF)
            if i:
                self.d.line((self.point(x,.783),self.point(x,.871)),fill=self.trim,width=2)

    def number_game(self):
        self.field_box(.042,.377,.267,.696)
        self.field_box(.293,.377,.953,.696)
        self.label(.156,.4,"WINNING NUMBERS",.207,.017)
        self.label(.626,.4,"YOUR NUMBERS",.49,.024)
        self.field_box(.042,.743,.953,.878)
        self.text(.073,.809,"BONUS",.029,.198,self.field_ink,"lm",SERIF)
        self.text(.718,.804,f"REVEAL A 7  /  ${self.rules['bonus_prize']}",.027,.421,self.field_ink,"mm")
        self.registered()
        self.label(.5,.717,"MATCH EITHER WINNING NUMBER TO WIN ITS PRIZE",.9,.021)
        self.label(.5,.895,"WINNING 7 PAYS ALL  /  YOUR 7 WINS ITS PRIZE",.91,.017)

    def tic_game(self):
        self.field_box(.061,.369,.702,.771)
        self.field_box(.720,.446,.943,.719)
        self.label(.377,.393,"THREE WINS IN A LINE",.60,.025)
        self.label(.832,.477,"BONUS",.188,.023)
        self.label(.833,.682,"GOLD WINS $10",.19,.017)
        self.registered()
        entries = sorted((row["line_count"],row["payout"]) for row in self.game["prize_table"] if row["line_count"])
        self.field_box(.058,.785,.944,.876)
        for i,(count,amount) in enumerate(entries):
            x = .058+(.886/len(entries))*(i+.5)
            self.label(x,.813,f"{count} LINE" if count==1 else f"{count} LINES",.183,.017)
            self.text(x,.848,f"${amount}",.032,.183,self.field_ink,family=SERIF)
        self.label(.5,.895,"MULTIPLE WIN LINES ADD UP",.87,.019)

    def holdem(self):
        for y1,y2,label_text in ((.293,.510,"YOUR HAND"),(.511,.715,"DEALER'S HAND")):
            self.field_box(.101,y1,.900,y2)
            self.label(.5,y1+.027,label_text,.63,.025)
        self.field_box(.113,.721,.884,.837)
        # The label is beside the independent wild-card well.
        self.label(.267,.776,"WILD CARD",.25,.023)
        self.label(.731,.776,"POCKET ACES",.264,.022)
        self.registered()
        self.label(.5,.861,"BEAT THE DEALER TO WIN YOUR HAND PRIZE",.87,.021)
        self.label(.5,.891,"WILD IMPROVES YOUR HAND  /  POCKET ACES WIN ALL",.882,.018)

    def crossword(self):
        self.field_box(.045,.292,.558,.808)
        self.field_box(.568,.331,.968,.808)
        self.label(.768,.379,"YOUR 18 LETTERS",.35,.028)
        for row in range(10):
            for col in range(11):
                x,y = .06+.50/11*col,.32+.48/10*row
                self.d.rectangle(self.box(x,y,.50/11,.48/10),
                    fill="#1b292c" if (row+col)%2==0 else "#172328",outline="#4a5657",width=2)
        self.registered(skip=("crossword",))
        self.label(.5,.830,"REVEAL THE LETTER BANK AND COMPLETE WHOLE WORDS",.91,.025)
        self.field_box(.053,.854,.946,.905)
        for index,(count, amount) in enumerate(self.rules["legend"].items()):
            self.label(.145+index*.177,.88,f"{count} WORDS  ${amount:,}",.169,.024)

    def bingo(self):
        self.field_box(.045,.240,.955,.440)
        self.label(.5,.268,"REVEAL 24 CALLER NUMBERS",.87,.028)
        for i in range(4):
            x=.039+i*.232
            self.field_box(x,.454,x+.223,.783)
            self.label(x+.112,.481,f"CARD {i+1}",.20,.023)
        self.registered()
        self.label(.5,.812,"MATCH YOUR CALLS  /  EACH COMPLETED CARD LINE PAYS",.92,.025)
        self.field_box(.052,.840,.949,.901)
        self.label(.5,.872,"Complete a blackout for the large prize",.87,.027)

    def vault(self):
        self.field_box(.086,.367,.914,.472)
        self.label(.500,.385,"MULTIPLIER  /  2x-20x",.72,.020)
        self.field_box(.084,.477,.916,.756)
        self.label(.500,.494,"MATCH CASH ON EACH LADDER RUNG",.76,.017)
        for x,l in ((.281,"GOLD BAR"),(.717,"FINAL VAULT")):
            self.field_box(x-.184,.766,x+.184,.874)
            self.label(x,.786,l,.34,.016)
        self.registered()
        self.label(.5,.889,"GOLD BAR WINS EVERY RUNG  /  FINAL VAULT HOLDS THE TOP PRIZE",.89,.015)

    def claim_strip(self):
        if self.style == "serif":
            self.rule(.029,.915,.971,self.ink,2)
            self.rule(.029,.922,.971,self.trim)
        else:
            self.perforation(.915)
        self.text(.042,.953,"Alternate print",.031 if self.wide else .024,.225,self.ink,"lm")
        self.text(.840,.953,"Claim",.031 if self.wide else .024,.128,self.ink,"mm")
        self.rect(0,.99,1,.01,self.accent)

    def render(self):
        self.masthead()
        self.hero()
        builders = {
            "two_fer":self.pair_game, "lucky_7s":self.number_game, "tic_tac_gold":self.tic_game,
            "high_roller_holdem":self.holdem, "crossword_corner":self.crossword,
            "bonus_bingo":self.bingo, "golden_vault":self.vault,
        }
        builders[self.layout]()
        self.claim_strip()


def print_editions(selected, output):
    catalog = read(ROOT / "data/games/scratch_print_catalog.json")
    definitions = {row["id"]:row for row in read(ROOT / "data/games/scratch_tickets.json")}
    plans = read(ROOT / "data/games/scratch_ticket_regions.json")
    output.mkdir(parents=True,exist_ok=True)
    for profile in catalog["sets"].values():
        for key in profile["titles"]:
            if key not in selected:
                continue
            design = catalog["prints"].get(key,{})
            game = definitions[design.get("layout",key)]
            plate = AlternatePlate(key,profile,design,game,plans)
            plate.render()
            plate.im.save(output / f"{key}.webp","WEBP",lossless=True,method=6)
            print(f"{key}: {plate.w} × {plate.h}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ids",nargs="*",metavar="print-id")
    parser.add_argument("--output-dir",type=Path,default=ART / "layers/alternate")
    args = parser.parse_args()
    invalid = set(args.ids) - PRINTS.keys()
    if invalid:
        parser.error("Unknown print IDs: " + ", ".join(sorted(invalid)))
    print_editions(args.ids or PRINTS,args.output_dir)
