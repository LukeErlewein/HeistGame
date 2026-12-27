"""How wide a text is in a font, read from the font file. Keeps words on their boards."""
import struct
from functools import lru_cache


@lru_cache(None)
def _load(path):
    d = open(path, "rb").read()
    tab = {d[12 + i * 16:16 + i * 16].decode("latin1"): struct.unpack(">II", d[20 + i * 16:28 + i * 16]) for i in range(struct.unpack(">H", d[4:6])[0])}
    u16 = lambda o: struct.unpack(">H", d[o:o + 2])[0]
    s16 = lambda o: struct.unpack(">h", d[o:o + 2])[0]
    em, many = u16(tab["head"][0] + 18), u16(tab["hhea"][0] + 34)
    wide = lambda g: u16(tab["hmtx"][0] + 4 * min(g, many - 1))
    cm, glyph = tab["cmap"][0], {}
    for i in range(u16(cm + 2)):
        o = cm + struct.unpack(">I", d[cm + 8 + i * 8:cm + 12 + i * 8])[0]
        if u16(o) != 4: continue
        k = u16(o + 6) // 2
        for j in range(k):
            end, start = u16(o + 14 + j * 2), u16(o + 16 + k * 2 + j * 2)
            delta, ro = s16(o + 16 + k * 4 + j * 2), o + 16 + k * 6 + j * 2
            for c in range(start, min(end, 0x2FFF) + 1):
                g = c if u16(ro) == 0 else u16(ro + u16(ro) + 2 * (c - start))
                glyph[c] = (g + delta) & 0xFFFF if g or u16(ro) == 0 else 0
    return em, wide, glyph, (s16(tab["hhea"][0] + 4) - s16(tab["hhea"][0] + 6)) / em


def measure(path, words, em_size):
    """Width and height in meters of the text at this size of the em square."""
    em, wide, glyph, line = _load(path)
    rows = words.split("\n")
    return max(sum(wide(glyph.get(ord(c), 0)) for c in r) for r in rows) / em * em_size, len(rows) * line * em_size
