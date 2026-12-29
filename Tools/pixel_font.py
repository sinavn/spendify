"""Build Spendify Grid from Vazirmatn-Medium.ttf with FontTools, retaining OpenType shaping."""
import sys
from collections import defaultdict
from math import ceil
from fontTools.ttLib import TTFont
from fontTools.pens.basePen import BasePen
from fontTools.pens.ttGlyphPen import TTGlyphPen

class Scan(BasePen):
    def __init__(self, glyphs, step):
        super().__init__(glyphs)
        self.step = step
        self.lines = defaultdict(list)

    def _moveTo(self, pt):
        self.start = self.last = pt

    def _lineTo(self, pt):
        x, y = self.last
        u, v = self.last = pt
        for row in range(ceil(min(y,v)/self.step-.5), ceil(max(y,v)/self.step-.5)):
            cut = x + (u-x)*((row+.5)*self.step-y)/(v-y)
            self.lines[row].append((round(cut/self.step), 1 if v>y else -1))

    def _closePath(self):
        self._lineTo(self.start)

    def _qCurveToOne(self, control, end):
        start = self.last
        for i in range(1,9):
            t = i/8
            self._lineTo(tuple((1-t)**2*a+2*t*(1-t)*b+t*t*c for a,b,c in zip(start,control,end)))

    def result(self):
        # Trace each connected outline once. Adjacent scanlines share no
        # internal edges, avoiding hairline seams when CoreText scales the font.
        pixels = set()
        for row, cuts in self.lines.items():
            level = 0
            for col, sign in sorted(cuts):
                if not level:
                    left = col
                level += sign
                if not level:
                    pixels.update((x, row) for x in range(left, col))

        edges = defaultdict(set)
        for x, y in pixels:
            if (x - 1, y) not in pixels:
                edges[x, y].add((0, 1))
            if (x, y + 1) not in pixels:
                edges[x, y + 1].add((1, 0))
            if (x + 1, y) not in pixels:
                edges[x + 1, y + 1].add((0, -1))
            if (x, y - 1) not in pixels:
                edges[x + 1, y].add((-1, 0))

        pen = TTGlyphPen(None)
        while edges:
            start = x, y = min(edges)
            direction = min(edges[start])
            pen.moveTo((x * self.step, y * self.step))
            while True:
                edges[x, y].remove(direction)
                if not edges[x, y]:
                    del edges[x, y]
                dx, dy = direction
                x, y = x + dx, y + dy
                if (x, y) == start:
                    break
                # At a diagonal contact, follow the clockwise boundary.
                choices = edges[x, y]
                turn = (dy, -dx) if (dy, -dx) in choices else min(choices)
                if turn != direction:
                    pen.lineTo((x * self.step, y * self.step))
                direction = turn
            pen.closePath()
        return pen.glyph()

font = TTFont(sys.argv[1])
glyphs = font.getGlyphSet()
digits = {name for code,name in font.getBestCmap().items() if chr(code).isdigit()}
replacements = {}
for name in font.getGlyphOrder():
    scan = Scan(glyphs, 96 if name in digits else 64)
    glyphs[name].draw(scan)
    replacements[name] = scan.result()
for name, glyph in replacements.items():
    if glyph.numberOfContours:
        font['glyf'][name] = glyph
        glyph.recalcBounds(font['glyf'])
        font['hmtx'][name] = (font['hmtx'][name][0], glyph.xMin)
del font['prep']
for record in font['name'].names:
    if record.nameID in (1,3,4,6,16,18,21,25):
        record.string = 'SpendifyGrid' if record.nameID == 6 else 'Spendify Grid'
    if record.nameID in (2,17):
        record.string = 'Regular'
font.save('Spendify/SpendifyGrid.ttf')
