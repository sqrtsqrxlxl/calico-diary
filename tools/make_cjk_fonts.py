"""Cuts the bundled Chinese and Japanese fonts out of Resource Han Rounded.

    python tools/make_cjk_fonts.py <folder with the three -VF.otf files>

Needs fonttools and skia-pathops. The originals (SIL Open Font License 1.1) are the CN, TW and
JP archives of https://github.com/CyanoHao/Resource-Han-Rounded/releases,
version 1.910. Each region keeps its own character shapes, and only the
characters in everyday use there; the system's font draws anything rarer.
"""

import sys
from pathlib import Path

import pathops
from fontTools import subset
from fontTools.cffLib.CFF2ToCFF import convertCFF2ToCFF
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.removeOverlaps import removeOverlaps
from fontTools.varLib import instancer

OUT = Path(__file__).resolve().parent.parent / 'assets' / 'fonts'

# Weights: the design weight, and what the file calls itself. The app asks for
# 500 to 900. Two files cover that when they say 600 and 800: 700 is taken from
# the heavier file, and 900 is near enough to 800 not to be thickened again.
WEIGHTS = {600: 500, 800: 760}


def double_byte(codec, leads, trails):
    found = set()
    for a in leads:
        for b in trails:
            try:
                text = bytes([a, b]).decode(codec)
            except UnicodeDecodeError:
                continue
            found.update(map(ord, text))
    return found


HIGH = range(0xA1, 0xFF)
# Left to the emoji font, or a sign inside an emoji would be drawn flat.
EMOJI = {0x203C, 0x2049, 0x2122, 0x2139, 0x3030, 0x303D, 0x3297, 0x3299}
EMOJI |= {0x260E, 0x2640, 0x2642, 0x25B6, 0x25C0, 0x25AA, 0x25AB}
EMOJI |= {0x2660, 0x2663, 0x2665, 0x2666, *range(0x2194, 0x219A)}
KANA = set(range(0x3040, 0x3100)) | set(range(0xFF00, 0xFFF0))
PUNCTUATION = set(range(0x3000, 0x3040)) | {0x30FB, 0x2014, 0x2026, 0x00B7}
REGIONS = {
    'SC': ('CN', double_byte('gb2312', HIGH, HIGH)),
    # Big5's first plane, the 5,401 common characters, with its symbols.
    'TC': (
        'TW',
        double_byte('big5', range(0xA1, 0xC7), [*range(0x40, 0x7F), *HIGH]),
    ),
    'JP': ('JP', double_byte('euc_jp', HIGH, HIGH)),
}


def merge_strokes(font):
    """Joins the strokes of each character into one outline.

    The original draws every stroke by itself, on top of the others. Flutter
    leaves a hollow spot wherever two of them cross, above all in large text.
    """
    # This one loses strokes in the merge at its own size, but not at ten times
    # that.
    name = font.getBestCmap().get(ord('與'))
    whole = pathops.Path()
    if name:
        glyphs = font.getGlyphSet()
        pen = whole.getPen(glyphSet=glyphs)
        glyphs[name].draw(TransformPen(pen, (10, 0, 0, 10, 0, 0)))
        whole.simplify(fix_winding=True)
    removeOverlaps(font, removeHinting=True)
    if name:
        strings = font['CFF '].cff[0].CharStrings
        old = strings[name]
        width = font['hmtx'][name][0] - old.private.nominalWidthX
        pen = T2CharStringPen(width, None)
        whole.draw(TransformPen(pen, (0.1, 0, 0, 0.1, 0, 0)))
        strings[name] = pen.getCharString(old.private, old.globalSubrs)


def main(source):
    for region, (original, characters) in REGIONS.items():
        found = next(Path(source).rglob(f'*{original}-VF.otf'))
        for weight, design in WEIGHTS.items():
            font = TTFont(found)
            options = subset.Options()
            options.layout_features = ['ccmp']
            options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
            options.notdef_outline = True
            options.drop_tables += ['VORG', 'vhea', 'vmtx', 'BASE', 'DSIG']
            cut = subset.Subsetter(options)
            # Latin is left to Nunito.
            cut.populate(
                unicodes={
                    c
                    for c in (characters | KANA | PUNCTUATION) - EMOJI
                    if c > 0x7F
                }
            )
            cut.subset(font)
            font = instancer.instantiateVariableFont(
                font, {'wght': design, 'ROND': 100}
            )
            convertCFF2ToCFF(font)
            # Nunito's line height, so mixed lines keep their rhythm.
            font['hhea'].ascent, font['hhea'].descent = 1011, -353
            font['hhea'].lineGap = 0
            os2 = font['OS/2']
            os2.sTypoAscender, os2.sTypoDescender = 1011, -353
            os2.sTypoLineGap = 0
            os2.usWinAscent, os2.usWinDescent = 1011, 353
            os2.usWeightClass = weight
            os2.fsSelection = 0x40
            font['head'].macStyle = 0
            family = f'Calico Rounded {region}'
            style = 'Medium' if weight == 600 else 'Bold'
            for id, text in {
                1: f'{family} {style}',
                2: 'Regular',
                3: f'{family} {style} 1.910',
                4: f'{family} {style}',
                6: f'CalicoRounded{region}-{style}',
            }.items():
                font['name'].removeNames(nameID=id)
                font['name'].setName(text, id, 3, 1, 0x409)
            target = OUT / f'CalicoRounded{region}-{weight}.otf'
            # The conversion renames the glyphs; the measurements still hold.
            font.recalcBBoxes = False
            font.save(target)
            # Read back first, so that the glyphs go by their new names.
            font = TTFont(target, lazy=False, recalcBBoxes=False)
            merge_strokes(font)
            font.save(target)
            print(target.name, len(font.getBestCmap()), target.stat().st_size)


if __name__ == '__main__':
    main(sys.argv[1])
