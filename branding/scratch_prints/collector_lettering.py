"""Drawn lettering for the Punchline wrappers. All output is SVG paths."""

# Letter strokes use a common 54-by-74 drawing grid. The title, count and
# overprint dies use distinct widths, terminals, stance, and line weight.
DIES = {
    "A": (54, "M4 74 26 2 51 74M13 48h28"),
    "B": (49, "M5 74V2h25q15 0 15 17 0 16-16 17H5m24 0q18 0 18 18T29 74H5"),
    "C": (50, "M46 13Q39 2 25 2 5 2 5 38t20 36q14 0 21-11"),
    "D": (54, "M6 74V2h15q27 0 27 36T21 74H6"),
    "E": (45, "M42 2H5v72h38M5 36h31"),
    "F": (45, "M42 2H5v72M5 35h31"),
    "G": (53, "M48 13Q41 2 26 2 5 2 5 38t21 36q15 0 22-9V41H30"),
    "H": (55, "M6 2v72M48 2v72M6 37h42"),
    "I": (24, "M12 2v72"),
    "J": (44, "M38 2v53q0 19-17 19-13 0-17-14"),
    "K": (52, "M5 2v72M47 2 5 42m16-17 28 49"),
    "L": (44, "M5 2v72h36"),
    "M": (66, "M5 74V2l28 45L61 2v72"),
    "N": (55, "M5 74V2l44 72V2"),
    "O": (55, "M27 2Q5 2 5 38t22 36q23 0 23-36T27 2Z"),
    "P": (49, "M5 74V2h22q17 0 17 19t-17 19H5"),
    "Q": (55, "M27 2Q5 2 5 38t22 36q23 0 23-36T27 2Zm8 53 16 25"),
    "R": (50, "M5 74V2h22q18 0 18 18T27 39H5m18 0 25 35"),
    "S": (49, "M45 12Q39 2 25 2 7 2 7 19q0 12 18 17 20 7 20 20 0 18-21 18-15 0-22-12"),
    "T": (53, "M2 2h49M26 2v72"),
    "U": (54, "M5 2v48q0 24 22 24t22-24V2"),
    "V": (53, "M3 2 26 74 50 2"),
    "W": (72, "M3 2 18 74l18-45 18 45L69 2"),
    "X": (53, "M3 2 49 74M49 2 3 74"),
    "Y": (53, "M3 2 26 39 50 2M26 39v35"),
    "Z": (52, "M5 2h42L4 74h45"),
    "1": (29, "m3 15 16-13v72"),
    "2": (49, "M4 18Q8 2 25 2t18 17q0 13-14 29L4 74h42"),
    "4": (47, "M36 74V2L3 50h42"),
}


# More structural accents than a typeset serif. Only the Sunday masthead
# uses these broad brackets and narrow upright counterforms.
SERIFS = {
    "A": "M-4 74h21m26 0h15", "D": "M-3 2h20M-3 74h20",
    "E": "M-3 2h21M-3 74h21", "I": "M1 2h22M1 74h22",
    "N": "M-4 74h21m21-72h20", "T": "M14 74h25",
    "U": "M-4 2h19m24 0h20", "Y": "M-4 2h18m26 0h19M15 74h22",
}

ROAD_ANGLES = {
    "D": "M5 74V2h23l18 18v36L28 74H5",
    "O": "M17 2h21l12 14v44L38 74H17L5 60V16Z",
    "R": "M5 74V2h29l13 12v15L33 43H5m23 0 20 31",
    "S": "M46 10 38 2H15L6 12v15l30 15 8 9v14l-9 9H14L5 65",
}
SIGN_BENDS = {
    "N": "M5 74V10q0-12 9-5L41 66q9 14 9 2V2",
    "O": "M15 71Q5 66 5 38 5 2 27 2t23 36Q50 71 33 74h-4",
    "T": "M3 7Q5 2 13 2h37M26 2v72",
}


def word_width(text, tracking):
    return sum(25 if ch == " " else DIES[ch][0]+tracking for ch in text)


def word(text, x, y, scale, tracking, ink, weight, style):
    body = []
    position = 0
    for letter in text:
        if letter == " ":
            position += 25
            continue
        width, path = DIES[letter]
        if style == "road":
            path = ROAD_ANGLES.get(letter,path)
        elif style == "tube":
            path = SIGN_BENDS.get(letter,path)
        local = f'translate({position} 0)'
        cap = "round" if style == "tube" else "square"
        body.append(f'<g transform="{local}" fill="none" stroke-linecap="{cap}" stroke-linejoin="{cap if cap == "round" else "bevel"}">')
        if style == "tube":
            base,core = ink
            body.append(f'<path d="{path}" stroke="{base}" stroke-width="{weight+7}"/>')
            body.append(f'<path d="{path}" stroke="{core}" stroke-width="{weight}"/>')
        else:
            body.append(f'<path d="{path}" stroke="{ink}" stroke-width="{weight}"/>')
        if style == "serif" and letter in SERIFS:
            body.append(f'<path d="{SERIFS[letter]}" stroke="{ink}" stroke-width="4.2"/>')
        body.append("</g>")
        position += width+tracking
    stance = " skewX(-10)" if style == "road" else ""
    return f'<g transform="translate({x} {y}) scale({scale}){stance}">'+ "".join(body) + "</g>"


def wrap(body, width, height):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">{body}</svg>'


def masthead(series, stock):
    if series == "roadside":
        # The stepped first line echoes the sloped enamel signs and rising
        # sleeve cuts. The understroke is one solid overprinted ink.
        backing = word("ROADSIDE",29,35,1.22,6,stock.accent,17,"road")
        backing += word("LOTTERY",66,139,1.30,8,stock.accent,17,"road")
        top = word("ROADSIDE",22,28,1.22,6,stock.paper,12,"road")
        top += word("LOTTERY",58,131,1.30,8,stock.paper,12,"road")
        underline = f'<path d="M57 241h253l-19 9H53z" fill="{stock.metal}"/>'
        return wrap(backing+top+underline,615,262)
    if series == "neon":
        inks = (stock.accent,stock.paper)
        body = word("NEON",18,18,1.66,13,inks,4.8,"tube")
        body += word("NIGHTS",24,154,1.03,13,inks,4.5,"tube")
        body += f'<path d="M18 246h278q12 0 19-13l11-20" fill="none" stroke="{stock.spot}" stroke-width="4"/>'
        return wrap(body,447,260)
    body = word("SUNDAY",17,12,1.31,9,stock.paper,10,"serif")
    body += word("EDITION",45,126,1.06,11,stock.paper,8,"serif")
    body += f'<path d="M18 112h394m-385 105h377m-372 7h367" stroke="{stock.metal}" stroke-width="3" fill="none"/>'
    return wrap(body,526,235)


def quantity(text, stamp_ink):
    width = word_width(text,9)+25
    return wrap(word(text,14,10,1,9,stamp_ink,9,"count"),width,95)


def edition_label(text, shade, silver, deep, height):
    width = 507
    tracking = 6
    scale = min(.88,(width-62)/word_width(text,tracking),(height-32)/74)
    x = round((width-word_width(text,tracking)*scale)/2)+2
    y = round((height-74*scale)/2)
    border = (
        f'<path d="M14 2h475l16 18v{height-39}l-16 17H14L2 {height-18}V20Z" fill="{shade}" stroke="{deep}" stroke-width="4"/>'
        f'<path d="M22 11h463l10 11m-473 {height-22}h463l10-11" fill="none" stroke="{silver}" stroke-width="2"/>'
        f'<path d="M17 {height//2}l6-6 6 6-6 6zM478 {height//2}l6-6 6 6-6 6z" fill="{silver}"/>'
    )
    return wrap(border+word(text,x,y,scale,tracking,deep,9,"count"),width,height)
