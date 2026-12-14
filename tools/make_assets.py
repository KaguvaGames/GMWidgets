"""Draws the demo's sprites and fonts and writes their .yy files. Run again after changing anything here.

    python tools/make_assets.py [NotoSansKR.ttf]

The fonts come from Noto Sans (SIL Open Font License); only the finished glyph pages are in the repo, so the TTF is
needed only to make them again. The sprites are drawn here with Pillow.
"""
import os, sys, uuid, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRJ = os.path.join(ROOT, 'source', 'GMWidgets_gml')
TTF = sys.argv[1] if len(sys.argv) > 1 else r'D:\Github\Mow-Chaos\tools\fonts\NotoSansKR.ttf'
S = 4   # drawn 4 times larger, then made smaller for smooth edges


def uid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'gmwidgets/' + s))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# ---- sprites ---------------------------------------------------------------------------------------------------------

def save_sprite(name, frames):
    w, h = frames[0].size
    d = os.path.join(PRJ, 'sprites', name)
    layer = uid(name + '/layer')
    ids = [uid('%s/%d' % (name, i)) for i in range(len(frames))]
    for i, im in zip(ids, frames):
        os.makedirs(os.path.join(d, 'layers', i), exist_ok=True)
        im.save(os.path.join(d, i + '.png'))
        im.save(os.path.join(d, 'layers', i, layer + '.png'))
    fr = ''.join('    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",},\n' % (i, i) for i in ids)
    keys = ''.join('''            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{
                "0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},
              },"Disabled":false,"id":"%s","IsCreationKey":false,"Key":%d.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,},
''' % (i, name, name, uid(i + '/key'), n) for n, i in enumerate(ids))
    write(os.path.join(d, name + '.yy'), '''{
  "$GMSprite":"v2",
  "%%Name":"%(n)s",
  "bboxMode":0,
  "bbox_bottom":%(b)d,
  "bbox_left":0,
  "bbox_right":%(r)d,
  "bbox_top":0,
  "collisionKind":1,
  "collisionTolerance":0,
  "DynamicTexturePage":false,
  "edgeFiltering":false,
  "For3D":false,
  "frames":[
%(fr)s  ],
  "gridX":0,
  "gridY":0,
  "height":%(h)d,
  "HTile":false,
  "layers":[
    {"$GMImageLayer":"","%%Name":"%(l)s","blendMode":0,"displayName":"default","isLocked":false,"name":"%(l)s","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,},
  ],
  "name":"%(n)s",
  "nineSlice":null,
  "origin":0,
  "parent":{"name":"Sprites","path":"folders/Demo/Sprites.yy",},
  "preMultiplyAlpha":false,
  "resourceType":"GMSprite",
  "resourceVersion":"2.0",
  "sequence":{
    "$GMSequence":"v1",
    "%%Name":"%(n)s",
    "autoRecord":true,
    "backdropHeight":768,
    "backdropImageOpacity":0.5,
    "backdropImagePath":"",
    "backdropWidth":1366,
    "backdropXOffset":0.0,
    "backdropYOffset":0.0,
    "events":{"$KeyframeStore<MessageEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MessageEventKeyframe>","resourceVersion":"2.0",},
    "eventStubScript":null,
    "eventToFunction":{},
    "length":%(len)d.0,
    "lockOrigin":false,
    "moments":{"$KeyframeStore<MomentsEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MomentsEventKeyframe>","resourceVersion":"2.0",},
    "name":"%(n)s",
    "playback":1,
    "playbackSpeed":30.0,
    "playbackSpeedType":0,
    "resourceType":"GMSequence",
    "resourceVersion":"2.0",
    "showBackdrop":true,
    "showBackdropImage":false,
    "timeUnits":1,
    "tracks":[
      {"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,"keyframes":{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
%(keys)s          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",},"modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,},
    ],
    "visibleRange":null,
    "volume":1.0,
    "xorigin":0,
    "yorigin":0,
  },
  "swatchColours":null,
  "swfPrecision":0.5,
  "textureGroupId":{"name":"Default","path":"texturegroups/Default",},
  "type":0,
  "VTile":false,
  "width":%(w)d,
}''' % dict(n=name, b=h - 1, r=w - 1, fr=fr, h=h, w=w, l=layer, len=len(frames), keys=keys))


def canvas(w, h):
    return Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))


def small(im):
    # colour under transparent pixels follows the edge, so filtering never shows a dark rim
    im = im.resize((im.width // S, im.height // S), Image.LANCZOS)
    bg = im.copy()
    for _ in range(3):
        bg = Image.alpha_composite(bg.filter(ImageFilter.GaussianBlur(2)), im)
    bg.putalpha(255)
    out = Image.composite(im, bg, im.getchannel('A').point(lambda a: 255 if a else 0))
    out.putalpha(im.getchannel('A'))
    return out


def ell(d, cx, cy, rx, ry, fill, **k):
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=fill, **k)


def arc(d, cx, cy, rx, ry, a, b, fill, width):
    d.arc([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], a, b, fill=fill, width=int(width * S))


def poly(d, pts, fill):
    d.polygon([(x * S, y * S) for x, y in pts], fill=fill)


OUT, BODY, BELLY, CHEEK, DARK = '#5B2E1F', '#FF9F45', '#FFE3BF', '#FF7A6B', '#3A1D14'


def pet(mood):
    """Mochi, a round orange fox cub, 256 x 256"""
    im = canvas(256, 256)
    d = ImageDraw.Draw(im)
    # tail
    ell(d, 212, 178, 36, 26, OUT); ell(d, 212, 178, 30, 20, BODY); ell(d, 228, 172, 15, 13, BELLY)
    # ears
    for m in (1, -1):
        f = lambda x: 128 + m * x
        poly(d, [(f(26), 70), (f(88), 4), (f(96), 98)], OUT)
        poly(d, [(f(36), 72), (f(82), 20), (f(88), 94)], BODY)
        poly(d, [(f(54), 70), (f(76), 38), (f(80), 80)], CHEEK)
    # body
    ell(d, 128, 146, 104, 94, OUT); ell(d, 128, 146, 97, 87, BODY)
    ell(d, 128, 186, 62, 45, BELLY)
    # feet
    for x in (88, 168):
        ell(d, x, 232, 26, 14, OUT); ell(d, x, 231, 20, 9, BELLY)
    # cheeks
    for x in (58, 198):
        ell(d, x, 150, 15, 10, CHEEK)
    # face
    if mood == 'sleepy':
        for x in (88, 168):
            arc(d, x, 124, 17, 12, 20, 160, DARK, 6)
        arc(d, 128, 148, 9, 6, 20, 160, DARK, 5)
    elif mood == 'hungry':
        for x in (88, 168):
            ell(d, x, 128, 15, 18, DARK); ell(d, x + 5, 121, 5, 6, 'white'); ell(d, x - 5, 136, 3, 3, 'white')
        for x, a, b in ((88, 200, 290), (168, 250, 340)):
            arc(d, x, 110, 20, 12, a, b, DARK, 5)
        arc(d, 128, 170, 14, 11, 200, 340, DARK, 6)
        ell(d, 214, 92, 9, 12, '#7FD4FF'); poly(d, [(206, 88), (222, 88), (214, 72)], '#7FD4FF')
    else:
        big = mood == 'excited'
        for x in (88, 168):
            if big:
                arc(d, x, 132, 17, 17, 200, 340, DARK, 7)
            else:
                ell(d, x, 126, 16, 19, DARK); ell(d, x + 6, 118, 6, 7, 'white'); ell(d, x - 5, 134, 3, 3, 'white')
        d.pieslice([(128 - 22) * S, (150 - 20) * S, (128 + 22) * S, (150 + 24) * S], 0, 180, fill=DARK)
        d.pieslice([(128 - 12) * S, (162 - 6) * S, (128 + 12) * S, (162 + 10) * S], 0, 180, fill=CHEEK)
    ell(d, 128, 143, 9, 6, DARK)
    if mood == 'sleepy':
        f = ImageFont.truetype(TTF, 40 * S); f.set_variation_by_axes([900])
        d.text((196 * S, 22 * S), 'z', font=f, fill='#B9C8FF'); f2 = ImageFont.truetype(TTF, 56 * S); f2.set_variation_by_axes([900])
        d.text((214 * S, -22 * S), 'z', font=f2, fill='#B9C8FF')
    if mood == 'excited':
        for x, y, r in ((30, 40, 12), (228, 46, 14), (236, 110, 8)):
            star(d, x, y, r, '#FFE066')
    return small(im)


def star(d, cx, cy, r, fill):
    poly(d, [(cx + (r if i % 2 == 0 else r * .42) * math.sin(i * math.pi / 5), cy - (r if i % 2 == 0 else r * .42) * math.cos(i * math.pi / 5)) for i in range(10)], fill)


def icon(kind):
    im = canvas(96, 96)
    d = ImageDraw.Draw(im)
    if kind == 'apple':
        ell(d, 36, 56, 25, 30, '#E8413C'); ell(d, 60, 56, 25, 30, '#E8413C'); ell(d, 32, 46, 7, 10, '#FF8A80')
        poly(d, [(45, 30), (51, 30), (54, 10), (48, 10)], '#6B4226'); ell(d, 64, 18, 13, 7, '#5CB85C')
    elif kind == 'ball':
        ell(d, 48, 48, 40, 40, '#3FA7F5'); d.pieslice([8 * S, 8 * S, 88 * S, 88 * S], 200, 260, fill='white')
        d.pieslice([8 * S, 8 * S, 88 * S, 88 * S], 20, 80, fill='#FFD447'); d.pieslice([8 * S, 8 * S, 88 * S, 88 * S], 290, 340, fill='#FF6B6B')
        ell(d, 48, 48, 10, 10, 'white')
    elif kind == 'heart':
        ell(d, 32, 36, 22, 22, '#FF5C7A'); ell(d, 64, 36, 22, 22, '#FF5C7A'); poly(d, [(12, 45), (84, 45), (48, 88)], '#FF5C7A'); ell(d, 27, 30, 7, 6, '#FFB3C1')
    elif kind == 'clock':
        ell(d, 48, 48, 38, 38, 'white'); ell(d, 48, 48, 30, 30, '#22304A')
        d.line([48 * S, 48 * S, 48 * S, 26 * S], fill='white', width=6 * S); d.line([48 * S, 48 * S, 62 * S, 54 * S], fill='white', width=6 * S)
    return small(im)


def crest(main, dark, shape):
    """A team shield, 160 x 160"""
    im = canvas(160, 160)
    d = ImageDraw.Draw(im)
    def shield(k, fill):
        pts = []
        for t in range(0, 41):
            a = t / 40
            pts.append((80 - 62 * k * math.cos(a * math.pi / 2) ** .75, 70 + 78 * k * math.sin(a * math.pi / 2)))
        pts += [(160 - x, y) for x, y in reversed(pts)]
        pts += [(80 + 62 * k, 70 - 56 * k), (80, 70 - 66 * k), (80 - 62 * k, 70 - 56 * k)]
        poly(d, pts, fill)
    shield(1, 'white'); shield(.9, dark); shield(.8, main)
    if shape == 'comet':
        for i, r in enumerate((26, 18, 11)):
            ell(d, 96 - i * 22, 58 + i * 18, r, r, '#FFF3C4' if i == 0 else '#FFD447')
        star(d, 96, 58, 20, '#FF8A3D')
    else:
        for y in (54, 76, 98):
            pts = [(34 + t, y + 8 * math.sin(t / 92 * math.pi * 4)) for t in range(0, 93, 2)]
            d.line([(x * S, yy * S) for x, yy in pts], fill='white', width=9 * S, joint='curve')
    return small(im)


def room(night):
    """The pet's room behind the widget, 676 x 708 (the large size at 2x)"""
    w, h = 676, 708
    top, low = ((38, 44, 92), (84, 70, 140)) if night else ((255, 214, 165), (255, 173, 133))
    im = Image.new('RGBA', (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        d.line([0, y, w, y], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, low)) + (255,))
    over = Image.new('RGBA', (w * 2, h * 2), (0, 0, 0, 0)); o = ImageDraw.Draw(over)
    tint = (255, 255, 255, 34)
    for cx, cy, r in ((90, 120, 130), (590, 80, 90), (620, 420, 160), (60, 560, 110), (340, 330, 70)):
        o.ellipse([(cx - r) * 2, (cy - r) * 2, (cx + r) * 2, (cy + r) * 2], fill=tint)
    if night:
        for i in range(26):
            x, y = (i * 137) % w, (i * 89) % (h // 2); r = 2 + i % 3
            o.ellipse([(x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2], fill=(255, 255, 255, 190))
    return Image.alpha_composite(im, over.resize((w, h), Image.LANCZOS))


# ---- fonts -----------------------------------------------------------------------------------------------------------

def make_font(name, weight, size=48):
    f = ImageFont.truetype(TTF, size); f.set_variation_by_axes([weight])
    chars = [c for c in range(32, 127)] + [c for c in range(161, 256) if c != 173] + [0x2013, 0x2014, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026]
    asc, desc = f.getmetrics(); line = asc + desc
    page = Image.new('L', (1024, 1024), 0); d = ImageDraw.Draw(page)
    x = y = 2; glyphs = {}
    for c in chars:
        ch = chr(c); l, t, r, b = f.getbbox(ch); adv = round(f.getlength(ch))
        w = max(1, r - l + 2)
        if x + w + 2 > 1024:
            x = 2; y += line + 2
        d.text((x - l + 1, y), ch, font=f, fill=255)
        glyphs[str(c)] = (c, line, l - 1 if c != 32 else 0, adv, w, x, y)
        x += w + 2
    H = 512 if y + line + 2 <= 512 else 1024
    page = page.crop((0, 0, 1024, H))
    img = Image.merge('RGBA', [Image.new('L', page.size, 255)] * 3 + [page])
    folder = os.path.join(PRJ, 'fonts', name); os.makedirs(folder, exist_ok=True); img.save(os.path.join(folder, name + '.png'))
    gl = ''.join('    "%s":{"character":%d,"h":%d,"offset":%d,"shift":%d,"w":%d,"x":%d,"y":%d,},\n' % ((k,) + glyphs[k]) for k in sorted(glyphs))
    write(os.path.join(folder, name + '.yy'), '''{
  "$GMFont":"",
  "%%Name":"%s",
  "AntiAlias":1,
  "applyKerning":0,
  "ascender":%d,
  "ascenderOffset":0,
  "bold":%s,
  "canGenerateBitmap":false,
  "charset":0,
  "first":0,
  "fontName":"Noto Sans",
  "glyphOperations":0,
  "glyphs":{
%s  },
  "hinting":0,
  "includeTTF":false,
  "interpreter":0,
  "italic":false,
  "kerningPairs":[],
  "last":0,
  "lineHeight":%d,
  "maintainGms1Font":false,
  "name":"%s",
  "parent":{"name":"Fonts","path":"folders/Demo/Fonts.yy",},
  "pointRounding":0,
  "ranges":[
    {"lower":32,"upper":127,},
    {"lower":161,"upper":255,},
  ],
  "regenerateBitmap":false,
  "resourceType":"GMFont",
  "resourceVersion":"2.0",
  "sampleText":"abcdef ABCDEF\\n0123456789",
  "sdfSpread":8,
  "size":%d.0,
  "styleName":"%s",
  "textureGroupId":{"name":"Default","path":"texturegroups/Default",},
  "TTFName":"",
  "usesSDF":false,
}''' % (name, asc, 'true' if weight > 500 else 'false', gl, line, name, round(size * .75), 'Bold' if weight > 500 else 'Regular'))


save_sprite('spr_wg_pet', [pet(m) for m in ('happy', 'hungry', 'sleepy', 'excited')])
save_sprite('spr_wg_icons', [icon(k) for k in ('apple', 'ball', 'heart', 'clock')])
save_sprite('spr_wg_teams', [crest('#E8413C', '#8E1F1C', 'comet'), crest('#2F7DE1', '#174A8C', 'waves')])
save_sprite('spr_wg_room', [room(False), room(True)])
make_font('fnt_wg', 420)
make_font('fnt_wg_bold', 760)
print('ok')
