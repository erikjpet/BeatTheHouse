"""Assign the four wrapper illustrations to one Alternate title each."""

from dataclasses import dataclass

from PIL import Image, ImageOps

from render import ART


@dataclass(frozen=True)
class Wrapper:
    variant: str
    subject: str
    lines: tuple[str, ...]
    ink: str
    accent: str
    trim: str
    crop: tuple[float, float, float, float]
    focus: float
    art_span: float = .487

    def lid_path(self, series):
        if (series, self.variant) == ("roadside", "blue"):
            return ART / "carton_lid.webp"
        return ART / "sets" / series / self.variant / "lid.webp"

    def single_path(self, series):
        if (series, self.variant) == ("roadside", "blue"):
            return ART / "ticket_pack.webp"
        return ART / "sets" / series / self.variant / "single.webp"

    def illustration(self, series, size):
        # The lid is the flat package master. Take its illustration side,
        # leaving the package wordmark behind so each ticket can typeset its own.
        with Image.open(self.lid_path(series)) as lid:
            x0, y0, x1, y1 = self.crop
            art = lid.convert("RGB").crop((round(lid.width*x0), round(lid.height*y0),
                                          round(lid.width*x1), round(lid.height*y1)))
        return ImageOps.fit(art, size, Image.Resampling.LANCZOS, centering=(.70,self.focus))


# The folder names identify the historical wrapper plates. Ticket edition,
# collation, and rarity come from the game and are independent of these names.
WRAPPERS = {
    "two_fer": Wrapper("blue", "Vinyl and sax player", ("2-FER",),
                       "#8b3025", "#d84d32", "#edc38c", (.565,.04,1,1), .53, .376),
    "lucky_7s": Wrapper("copper", "Brass saxophone", ("LUCKY", "7S"),
                        "#371c19", "#c96d34", "#edb76f", (.558,.01,1,1), .34),
    "mile_marker": Wrapper("ivory", "Highway cruiser", ("MILE MARKER",),
                           "#173028", "#cc4a2d", "#dfbf81", (.54,.285,1,1), .37, .392),
    "pit_stop_gold": Wrapper("original", "Stage microphone", ("PIT STOP", "GOLD"),
                             "#142b29", "#b67a2d", "#e7bd70", (.561,.01,1,1), .17),
    "tic_tac_gold": Wrapper("blue", "Motor-lodge star", ("TIC TAC", "GOLD"),
                            "#251f3a", "#d65d80", "#87bcad", (.549,0,1,1), .25),
    "high_roller_holdem": Wrapper("original", "Moonlit marquee", ("HIGH ROLLER", "HOLD’EM"),
                                  "#241f3a", "#dc526d", "#eed09c", (.537,0,1,1), .42),
    "neon_sevens": Wrapper("ivory", "Jukebox", ("NEON", "SEVENS"),
                           "#32203c", "#bb70a3", "#aec898", (.523,0,1,1), .32),
    "last_call": Wrapper("copper", "Cocktail glass", ("LAST CALL",),
                         "#332037", "#dd6637", "#f0b57c", (.551,.03,1,1), .37, .367),
    "crossword_corner": Wrapper("copper", "Crossword and pencil", ("Crossword Corner",),
                                "#34271f", "#b44933", "#dcc085", (.538,0,1,1), .39),
    "bonus_bingo": Wrapper("blue", "Rotary press", ("Bonus Bingo",),
                           "#182f2b", "#5f8f80", "#b8c39c", (.54,.326,1,1), .38, .30),
    "golden_vault": Wrapper("original", "Weekend broadsheet", ("The Golden", "Vault"),
                             "#1a2b34", "#b66f4f", "#e3c49c", (.531,0,1,1), .40),
    "double_feature": Wrapper("ivory", "Twin-reel projector", ("Double Feature",),
                              "#1c3028", "#598467", "#bcc999", (.534,0,1,1), .29, .372),
}
