"""Assign the four wrapper illustrations to one Alternate title each."""

from dataclasses import dataclass

from PIL import Image, ImageOps

from render import ART


@dataclass(frozen=True)
class Wrapper:
    variant: str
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

    def illustration(self, series, size):
        # Use the illustration side of the flat lid so each ticket can typeset its own title.
        with Image.open(self.lid_path(series)) as lid:
            x0, y0, x1, y1 = self.crop
            art = lid.convert("RGB").crop((round(lid.width*x0), round(lid.height*y0),
                                          round(lid.width*x1), round(lid.height*y1)))
        return ImageOps.fit(art, size, Image.Resampling.LANCZOS, centering=(.70,self.focus))


# Wrapper names identify the original plates. Game data owns rarity, edition and collation.
WRAPPERS = {
    "two_fer": Wrapper("blue", ("2-FER",),
                       "#8b3025", "#d84d32", "#edc38c", (.565,.04,1,1), .53, .376),
    "lucky_7s": Wrapper("copper", ("LUCKY", "7S"),
                        "#371c19", "#c96d34", "#edb76f", (.558,.01,1,1), .34),
    "mile_marker": Wrapper("ivory", ("MILE MARKER",),
                           "#173028", "#cc4a2d", "#dfbf81", (.54,.285,1,1), .37, .392),
    "pit_stop_gold": Wrapper("original", ("PIT STOP", "GOLD"),
                             "#142b29", "#b67a2d", "#e7bd70", (.561,.01,1,1), .17),
    "tic_tac_gold": Wrapper("blue", ("TIC TAC", "GOLD"),
                            "#251f3a", "#d65d80", "#87bcad", (.549,0,1,1), .25),
    "high_roller_holdem": Wrapper("original", ("HIGH ROLLER", "HOLD’EM"),
                                  "#241f3a", "#dc526d", "#eed09c", (.537,0,1,1), .42),
    "neon_sevens": Wrapper("ivory", ("NEON", "SEVENS"),
                           "#32203c", "#bb70a3", "#aec898", (.523,0,1,1), .32),
    "last_call": Wrapper("copper", ("LAST CALL",),
                         "#332037", "#dd6637", "#f0b57c", (.551,.03,1,1), .37, .367),
    "crossword_corner": Wrapper("copper", ("Crossword Corner",),
                                "#34271f", "#b44933", "#dcc085", (.538,0,1,1), .39),
    "bonus_bingo": Wrapper("blue", ("Bonus Bingo",),
                           "#182f2b", "#5f8f80", "#b8c39c", (.54,.326,1,1), .38, .30),
    "golden_vault": Wrapper("original", ("The Golden", "Vault"),
                             "#1a2b34", "#b66f4f", "#e3c49c", (.531,0,1,1), .40),
    "double_feature": Wrapper("ivory", ("Double Feature",),
                              "#1c3028", "#598467", "#bcc999", (.534,0,1,1), .29, .372),
}
