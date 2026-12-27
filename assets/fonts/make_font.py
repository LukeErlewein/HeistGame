"""Draws the game's own font and saves it as two TTF files. Plain Python.

    python assets/fonts/make_font.py

Each letter is a few straight pen strokes. The pen is a rectangle that is taller
than it is wide, so flat strokes come out thick and upright ones thin, which is
backwards from normal type. Change the pen sizes at the bottom to change the look.
"""
import os
import struct

CAP, X, DESC = 700, 520, -170

# Capitals and digits: y 0 is the baseline and 1 the cap height.
UPPER = {
"A": (560, "0,0 0,.62 .3,1 .7,1 1,.62 1,0|0,.36 1,.36"),
"B": (550, "0,0 0,1 .7,1 .94,.78 .7,.53 0,.53|.7,.53 1,.27 .74,0 0,0"),
"C": (540, "1,.74 .74,1 .26,1 0,.74 0,.26 .26,0 .74,0 1,.26"),
"D": (560, "0,0 0,1 .64,1 1,.7 1,.3 .64,0 0,0"),
"E": (500, "1,1 0,1 0,0 1,0|0,.52 .72,.52"),
"F": (490, "1,1 0,1 0,0|0,.5 .74,.5"),
"G": (560, "1,.76 .74,1 .26,1 0,.74 0,.26 .26,0 .74,0 1,.24 1,.46 .56,.46"),
"H": (570, "0,0 0,1|1,0 1,1|0,.52 1,.52"),
"I": (330, "0,1 1,1|.5,1 .5,0|0,0 1,0"),
"J": (450, ".3,1 1,1 1,.24 .74,0 .24,0 0,.26"),
"K": (560, "0,0 0,1|1,1 .3,.52 0,.52|.3,.52 1,0"),
"L": (480, "0,1 0,0 1,0"),
"M": (690, "0,0 0,1 .5,.4 1,1 1,0"),
"N": (590, "0,0 0,1 1,0 1,1"),
"O": (580, ".28,0 0,.28 0,.72 .28,1 .72,1 1,.72 1,.28 .72,0 .28,0"),
"P": (540, "0,0 0,1 .7,1 1,.76 .7,.44 0,.44"),
"Q": (590, ".28,0 0,.28 0,.72 .28,1 .72,1 1,.72 1,.28 .72,0 .28,0|.58,.3 1,-.12"),
"R": (560, "0,0 0,1 .7,1 .97,.77 .7,.5 0,.5|.56,.5 1,0"),
"S": (530, "1,.76 .76,1 .24,1 0,.78 .22,.54 .78,.48 1,.24 .76,0 .24,0 0,.24"),
"T": (530, "0,1 1,1|.5,1 .5,0"),
"U": (570, "0,1 0,.26 .26,0 .74,0 1,.26 1,1"),
"V": (560, "0,1 .5,0 1,1"),
"W": (760, "0,1 .25,0 .5,.66 .75,0 1,1"),
"X": (560, "0,0 1,1|0,1 1,0"),
"Y": (550, "0,1 .5,.46 1,1|.5,.46 .5,0"),
"Z": (530, "0,1 1,1 0,0 1,0"),
"0": (540, ".28,0 0,.28 0,.72 .28,1 .72,1 1,.72 1,.28 .72,0 .28,0|.5,.5"),
"1": (400, ".05,.76 .5,1 .5,0|0,0 1,0"),
"2": (520, "0,.76 .26,1 .74,1 1,.74 1,.62 0,0 1,0"),
"3": (520, "0,.8 .24,1 .74,1 .98,.77 .74,.53 .36,.53|.74,.53 1,.26 .74,0 .24,0 0,.2"),
"4": (550, ".72,0 .72,1 0,.28 1,.28"),
"5": (520, ".94,1 .06,1 .06,.58 .7,.58 1,.34 1,.24 .74,0 .24,0 0,.2"),
"6": (530, ".94,.84 .74,1 .28,1 0,.72 0,.26 .26,0 .74,0 1,.26 .74,.52 0,.48"),
"7": (500, "0,1 1,1 .34,0"),
"8": (540, ".28,.53 .04,.77 .28,1 .72,1 .96,.77 .72,.53 .28,.53 0,.27 .28,0 .72,0 1,.27 .72,.53"),
"9": (530, ".06,.16 .26,0 .72,0 1,.28 1,.74 .74,1 .26,1 0,.74 .26,.48 1,.52"),
"&": (620, "1,0 .16,.8 .36,1 .56,1 .72,.82 .04,.36 .04,.2 .26,0 .6,0 1,.42"),
"?": (480, "0,.78 .26,1 .74,1 1,.76 1,.66 .5,.42 .5,.34|.5,0"),
"!": (200, ".5,1 .5,.36|.5,0"),
"/": (420, "0,-.08 1,1.06"), "\\": (420, "0,1.06 1,-.08"),
"%": (680, "0,1 .28,1 .28,.72 0,.72 0,1|.86,1 .14,0|.72,.28 1,.28 1,0 .72,0 .72,.28"),
"#": (620, ".28,0 .36,1|.66,0 .74,1|0,.68 1,.68|0,.32 1,.32"),
"@": (700, ".7,.34 .36,.34 .36,.66 .7,.66 .7,.34 1,.34 1,.76 .76,1 .24,1 0,.76 0,.24 .24,0 .9,0"),
"$": (530, "1,.76 .76,1 .24,1 0,.78 .22,.54 .78,.48 1,.24 .76,0 .24,0 0,.24|.5,1.1 .5,-.1"),
"(": (300, "1,1.08 .1,.76 .1,.24 1,-.08"), ")": (300, "0,1.08 .9,.76 .9,.24 0,-.08"),
"[": (300, "1,1.05 0,1.05 0,-.05 1,-.05"), "]": (300, "0,1.05 1,1.05 1,-.05 0,-.05"),
"{": (320, "1,1.05 .5,1 .5,.6 0,.5 .5,.4 .5,0 1,-.05"), "}": (320, "0,1.05 .5,1 .5,.6 1,.5 .5,.4 .5,0 0,-.05"),
"+": (480, "0,.44 1,.44|.5,.8 .5,.08"), "-": (380, "0,.42 1,.42"), "=": (480, "0,.64 1,.64|0,.26 1,.26"),
"_": (500, "0,-.12 1,-.12"), "*": (400, "0,.7 1,.7|.2,1 .8,.4|.8,1 .2,.4"),
"<": (460, "1,.86 0,.46 1,.06"), ">": (460, "0,.86 1,.46 0,.06"),
"|": (180, ".5,1.1 .5,-.1"), "^": (460, "0,.6 .5,1 1,.6"), "~": (500, "0,.36 .3,.52 .7,.36 1,.52"),
".": (190, ".5,0"), ",": (200, ".6,0 .3,-.2"), ":": (190, ".5,.6|.5,0"), ";": (200, ".6,.6|.6,0 .3,-.2"),
"'": (170, ".5,1 .5,.8"), '"': (290, ".1,1 .1,.8|.9,1 .9,.8"), "`": (240, "0,1 1,.8"),
"\u2019": (170, ".6,1 .3,.8"), "\u2013": (480, "0,.42 1,.42"), "\u2014": (760, "0,.42 1,.42"),
"\u2022": (260, ".5,.42"), "\u00d7": (460, "0,.1 1,.8|0,.8 1,.1"), "\u2026": (560, "0,0|.5,0|1,0"),
}
# Small letters: y 1 is the top of an x, 2 is the cap height, -1 the descender.
LOWER = {
"a": (480, ".06,.86 .26,1 .74,1 1,.76 1,0|1,.54 .24,.54 0,.28 .24,0 1,.06"),
"b": (490, "0,2 0,0 .72,0 1,.28 1,.72 .72,1 0,1"),
"c": (450, "1,.8 .74,1 .28,1 0,.72 0,.28 .28,0 .74,0 1,.2"),
"d": (490, "1,2 1,0 .28,0 0,.28 0,.72 .28,1 1,1"),
"e": (480, "0,.5 1,.5 1,.74 .74,1 .26,1 0,.72 0,.28 .26,0 .94,0"),
"f": (370, "1,2 .56,2 .34,1.7 .34,0|0,1 .92,1"),
"g": (490, "1,1 .28,1 0,.72 0,.32 .28,.06 1,.06|1,1 1,-.7 .74,-1 .1,-1"),
"h": (480, "0,2 0,0|0,1 .72,1 1,.72 1,0"),
"i": (280, ".06,1 .5,1 .5,0|0,0 1,0|.5,1.78"),
"j": (300, ".2,1 .8,1 .8,-.66 .5,-1 0,-1|.8,1.78"),
"k": (470, "0,2 0,0|.96,1 .3,.5 0,.5|.3,.5 1,0"),
"l": (280, ".06,2 .5,2 .5,0|0,0 1,0"),
"m": (700, "0,0 0,1 .38,1 .5,.8 .5,0|.5,.8 .62,1 .88,1 1,.78 1,0"),
"n": (480, "0,0 0,1 .72,1 1,.72 1,0"),
"o": (490, ".28,0 0,.28 0,.72 .28,1 .72,1 1,.72 1,.28 .72,0 .28,0"),
"p": (490, "0,-1 0,1 .72,1 1,.72 1,.28 .72,0 0,0"),
"q": (490, "1,-1 1,1 .28,1 0,.72 0,.28 .28,0 1,0"),
"r": (390, "0,0 0,1 .7,1 1,.76"),
"s": (440, ".98,.86 .78,1 .22,1 0,.78 .22,.54 .78,.46 1,.22 .78,0 .22,0 0,.14"),
"t": (370, ".36,1.7 .36,.24 .6,0 1,0|0,1 .92,1"),
"u": (480, "0,1 0,.28 .28,0 1,0|1,1 1,0"),
"v": (470, "0,1 .5,0 1,1"),
"w": (680, "0,1 .26,0 .5,.76 .74,0 1,1"),
"x": (470, "0,0 1,1|0,1 1,0"),
"y": (480, "0,1 0,.32 .28,.06 1,.06|1,1 1,-.7 .74,-1 .1,-1"),
"z": (450, "0,1 1,1 0,0 1,0"),
}


def hull(points):
    points = sorted(set(points))
    def half(side):
        out = []
        for p in side:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) \
                    - (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(p)
        return out[:-1]
    # Reversed, because TrueType outlines run clockwise.
    return (half(points) + half(points[::-1]))[::-1]


def draw(width, strokes, small, pen_w, pen_h, bearing):
    def place(point):
        x, y = (float(v) for v in point.split(","))
        gx = bearing + pen_w / 2 + x * (width - pen_w)
        if not small:
            return gx, pen_h / 2 + y * (CAP - pen_h)
        low, high = pen_h / 2, X - pen_h / 2
        if y > 1:
            return gx, high + (y - 1) * (CAP - pen_h / 2 - high)
        if y < 0:
            return gx, low + y * (low - (DESC + pen_h / 2))
        return gx, low + y * (high - low)

    shapes = []
    for stroke in strokes.split("|"):
        dots = [place(p) for p in stroke.split()]
        for a, b in zip(dots, dots[1:] or dots):
            corners = [(round(p[0] + sx * pen_w / 2), round(p[1] + sy * pen_h / 2))
                       for p in (a, b) for sx in (-1, 1) for sy in (-1, 1)]
            shapes.append(hull(corners))
    return shapes


def glyph_bytes(shapes):
    if not shapes:
        return b""
    points = [p for s in shapes for p in s]
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    ends, n = [], -1
    for s in shapes:
        n += len(s)
        ends.append(n)
    data = struct.pack(">hhhhh", len(shapes), min(xs), min(ys), max(xs), max(ys))
    data += b"".join(struct.pack(">H", e) for e in ends) + struct.pack(">H", 0)
    data += b"\x01" * len(points)
    for axis in (xs, ys):
        last = 0
        for v in axis:
            data += struct.pack(">h", v - last)
            last = v
    return data + b"\0" * (-len(data) % 4)


def build(path, name, pen_w, pen_h, bearing):
    glyphs = [(500, draw(420, "0,0 0,1 1,1 1,0 0,0", False, pen_w, pen_h, bearing)), (300, [])]
    chars = {32: 1, 160: 1}
    for table, small in ((UPPER, False), (LOWER, True)):
        for char, (width, strokes) in table.items():
            chars[ord(char)] = len(glyphs)
            glyphs.append((width + bearing * 2, draw(width, strokes, small, pen_w, pen_h, bearing)))
    chars[0x2018] = chars[ord("'")]
    chars[0x201C] = chars[0x201D] = chars[ord('"')]

    glyf, loca = b"", [0]
    for _, shapes in glyphs:
        glyf += glyph_bytes(shapes)
        loca.append(len(glyf))
    every = [p for _, shapes in glyphs for s in shapes for p in s]
    x0, x1 = min(p[0] for p in every), max(p[0] for p in every)
    y0, y1 = min(p[1] for p in every), max(p[1] for p in every)
    lefts = [min((p[0] for s in shapes for p in s), default=0) for _, shapes in glyphs]

    codes = sorted(chars) + [0xFFFF]
    n = len(codes)
    power = 1
    while power * 2 <= n:
        power *= 2
    deltas = [(chars.get(c, 0) - c) & 0xFFFF if c != 0xFFFF else 1 for c in codes]
    sub = struct.pack(">HHHH", n * 2, power * 2, power.bit_length() - 1, (n - power) * 2)
    sub += b"".join(struct.pack(">H", c) for c in codes) + b"\0\0"
    sub += b"".join(struct.pack(">H", c) for c in codes)
    sub += b"".join(struct.pack(">H", d) for d in deltas) + b"\0\0" * n
    cmap = struct.pack(">HHHHI", 0, 1, 3, 1, 12) + struct.pack(">HHH", 4, len(sub) + 6, 0) + sub

    names = {1: name, 2: "Regular", 3: name, 4: name, 5: "Version 1.0", 6: name.replace(" ", "")}
    records, text = b"", b""
    for key, value in names.items():
        raw = value.encode("utf-16-be")
        records += struct.pack(">HHHHHH", 3, 1, 0x409, key, len(raw), len(text))
        text += raw
    tables = {
        b"cmap": cmap, b"glyf": glyf,
        b"head": struct.pack(">IIIIHHQQhhhhHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, 1000,
                             0, 0, x0, y0, x1, y1, 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">IhhhHhhhhhhhhhhhH", 0x10000, 860, -230, 0,
                             max(g[0] for g in glyphs), 0, 0, x1, 1, 0, 0, 0, 0, 0, 0, 0, len(glyphs)),
        b"hmtx": b"".join(struct.pack(">Hh", g[0], l) for g, l in zip(glyphs, lefts)),
        b"loca": b"".join(struct.pack(">I", o) for o in loca),
        b"maxp": struct.pack(">IHHHHHHHHHHHHHH", 0x10000, len(glyphs),
                             max(len(s) for g in glyphs for s in g[1]) * 30, 40, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"name": struct.pack(">HHH", 0, len(names), 6 + len(records)) + records + text,
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -100, 50, 0, 0, 0, 0, 0),
    }
    offset, head, body = 12 + 16 * len(tables), b"", b""
    for tag, data in sorted(tables.items()):
        padded = data + b"\0" * (-len(data) % 4)
        total = sum(struct.unpack(">%dI" % (len(padded) // 4), padded)) & 0xFFFFFFFF
        head += tag + struct.pack(">III", total, offset + len(body), len(data))
        body += padded
    with open(path, "wb") as file:
        file.write(struct.pack(">IHHHH", 0x10000, len(tables), 128, 3, len(tables) * 16 - 128) + head + body)


here = os.path.dirname(os.path.abspath(__file__))
build(os.path.join(here, "ozmo_text.ttf"), "Ozmo Text", 74, 98, 38)
build(os.path.join(here, "ozmo_poster.ttf"), "Ozmo Poster", 84, 190, 26)
