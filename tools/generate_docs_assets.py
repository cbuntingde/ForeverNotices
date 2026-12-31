"""Generate original ForeverNotices documentation images.

Uses only vector primitives and system fonts; no Blizzard or third-party art.
Outputs banner.png and clearly labeled concept mockups under docs/images/.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "images"
OUT.mkdir(parents=True, exist_ok=True)
S = 2

BG = (17, 18, 20)
PANEL = (27, 29, 33)
PANEL2 = (33, 37, 42)
EDGE = (94, 77, 54)
GOLD = (232, 186, 102)
TEXT = (240, 232, 217)
MUTED = (184, 184, 176)
RED = (255, 135, 115)
GREEN = (145, 217, 161)
ACCENT_SEL = (74, 59, 38)


def font(name, size):
    paths = {
        "bold": ["C:/Windows/Fonts/georgiab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"],
        "serif": ["C:/Windows/Fonts/georgia.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"],
        "mono": ["C:/Windows/Fonts/consolab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"],
        "mono_r": ["C:/Windows/Fonts/consola.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"],
    }
    for p in paths.get(name, paths["serif"]):
        try:
            return ImageFont.truetype(p, int(size * S))
        except OSError:
            continue
    return ImageFont.load_default()


def gradient(w, h, top, bottom):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return img.convert("RGBA")


def sc(v):
    return int(round(v * S))


def rr(d, box, radius, fill=None, outline=None, width=1):
    d.rounded_rectangle([sc(box[0]), sc(box[1]), sc(box[2]), sc(box[3])], radius=sc(radius), fill=fill,
                        outline=outline, width=max(1, sc(width)))


def rect(d, box, fill=None, outline=None, width=1):
    d.rectangle([sc(box[0]), sc(box[1]), sc(box[2]), sc(box[3])], fill=fill, outline=outline, width=max(1, sc(width)))


def line(d, xy, fill, width=1):
    d.line([(sc(x), sc(y)) for x, y in xy], fill=fill, width=max(1, sc(width)))


def text(d, xy, value, fnt, fill, anchor="la"):
    d.text((sc(xy[0]), sc(xy[1])), value, font=fnt, fill=fill, anchor=anchor)


def bell(d, cx, cy, scale):
    pts = [(18, 37), (21, 33), (22, 24), (24, 20), (28, 17), (30, 16), (30, 13), (34, 13),
           (34, 16), (38, 18), (42, 22), (43, 33), (46, 37), (49, 40), (49, 43), (15, 43), (15, 40)]
    poly = [(sc(cx + (x - 32) * scale), sc(cy + (y - 32) * scale)) for x, y in pts]
    d.polygon(poly, fill=GOLD)
    d.ellipse([sc(cx + (26 - 32) * scale), sc(cy + (43.5 - 32) * scale),
               sc(cx + (38 - 32) * scale), sc(cy + (52 - 32) * scale)], fill=(227, 166, 66))
    star = [(46, 10), (48, 15), (53, 17), (48, 19), (46, 24), (44, 19), (39, 17), (44, 15)]
    d.polygon([(sc(cx + (x - 32) * scale), sc(cy + (y - 32) * scale)) for x, y in star], fill=(255, 244, 185))


def emblem(d, cx, cy, radius):
    d.ellipse([sc(cx - radius), sc(cy - radius), sc(cx + radius), sc(cy + radius)], fill=(18, 28, 37), outline=EDGE, width=sc(4))
    d.ellipse([sc(cx - radius + 8), sc(cy - radius + 8), sc(cx + radius - 8), sc(cy + radius - 8)], outline=(120, 96, 58), width=sc(2))
    bell(d, cx, cy + radius * 0.06, radius / 32 * 0.86)


def save(img, name):
    img = img.resize((img.width // S, img.height // S), Image.LANCZOS)
    path = OUT / name
    img.save(path, "PNG", optimize=True)
    print(path)


def glow(img, cx, cy, rx, ry, color, blur):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([sc(cx - rx), sc(cy - ry), sc(cx + rx), sc(cy + ry)], fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(blur * S))
    img.alpha_composite(layer)


def badge(d, value, y=16):
    f = font("mono", 13)
    w = d.textlength(value, font=f) / S + 28
    rr(d, (24, y, 24 + w, y + 28), 5, fill=(45, 26, 22), outline=(150, 78, 60), width=1)
    text(d, (24 + 14, y + 14), value, f, (255, 196, 168), "lm")


def banner():
    W, H = 1280, 360
    img = gradient(W * S, H * S, (24, 26, 30), (12, 13, 15))
    glow(img, 190, 180, 190, 150, (232, 186, 102, 36), 55)
    d = ImageDraw.Draw(img)
    rr(d, (18, 18, W - 18, H - 18), 18, outline=EDGE, width=3)
    rr(d, (27, 27, W - 27, H - 27), 13, outline=(120, 96, 58), width=1)
    emblem(d, 188, 180, 108)
    text(d, (352, 96), "ForeverNotices", font("bold", 82), TEXT)
    line(d, [(356, 205), (1118, 205)], EDGE, 1)
    text(d, (356, 222), "Personal aura reminders for World of Warcraft Forever", font("serif", 26), MUTED)
    text(d, (356, 274), "MISSING  ·  EXPIRING  ·  ACTIVE", font("mono", 16), GOLD)
    rr(d, (352, 306, 640, 336), 15, fill=(27, 29, 33), outline=EDGE, width=1)
    text(d, (366, 321), "Version 0.3.1  ·  Interface 16001", font("mono_r", 13), MUTED, "lm")
    save(img, "banner.png")


def notice_card(img, x, y, w, h, kicker, role, title, body, alpha=1.0):
    fill = PANEL
    layer = Image.new("RGBA", (sc(w), sc(h)), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([0, 0, sc(w) - 1, sc(h) - 1], radius=sc(3), fill=fill, outline=EDGE, width=max(1, sc(1)))
    accent = RED if role == "red" else GOLD if role == "gold" else GREEN
    ld.rectangle([0, 0, sc(4), sc(h)], fill=accent)
    ix, iy, size = 15, (h - 42) / 2, 42
    ld.ellipse([sc(ix), sc(iy), sc(ix + size), sc(iy + size)], fill=(18, 28, 37), outline=EDGE, width=max(1, sc(1)))
    bell(ld, ix + size / 2, iy + size / 2, 0.62)
    kf = font("mono", 11)
    tf = font("bold", 19)
    bf = font("serif", 14)
    text(ld, (70, 8), kicker, kf, accent)
    text(ld, (70, 25), title, tf, TEXT)
    text(ld, (70, 51), body, bf, MUTED)
    if alpha < 1:
        layer.putalpha(layer.getchannel("A").point(lambda a: int(a * alpha)))
    img.alpha_composite(layer, (sc(x), sc(y)))


def notice_concept():
    W, H = 1000, 360
    img = gradient(W * S, H * S, (25, 27, 31), (12, 13, 15))
    d = ImageDraw.Draw(img)
    badge(d, "CONCEPT MOCKUP — NOT AN IN-GAME SCREENSHOT")
    text(d, (W / 2, 88), "Center-screen notices", font("bold", 26), TEXT, "ma")
    text(d, (W / 2, 124), "Hold for about four seconds, fade out, stack up to five.", font("serif", 15), MUTED, "ma")
    notice_card(img, 220, 168, 560, 78, "MISSING", "red", "Aspect of the Hawk is missing", "Your attack power aspect is missing.")
    notice_card(img, 220, 244, 560, 78, "EXPIRING SOON", "gold", "Demon Armor", "42s left. Your defensive armor buff is missing.", 0.72)
    text(d, (W / 2, 334), "Layout and palette illustration only; actual appearance depends on UI scale and LibForeverUI.", font("serif", 12), MUTED, "ma")
    save(img, "notice-concept.png")


def checkbox(d, x, y, label, checked):
    rr(d, (x, y, x + 16, y + 16), 2, fill=(22, 24, 27), outline=EDGE, width=1)
    if checked:
        line(d, [(x + 3, y + 8), (x + 7, y + 12), (x + 13, y + 4)], GOLD, 2)
    text(d, (x + 24, y + 8), label, font("serif", 12), TEXT, "lm")


def btn(d, box, label, primary=False):
    rr(d, box, 3, fill=(62, 48, 30) if primary else (37, 41, 47), outline=GOLD if primary else EDGE, width=1)
    text(d, ((box[0] + box[2]) / 2, (box[1] + box[3]) / 2), label, font("serif", 12), TEXT if not primary else (255, 238, 200), "mm")


def field(d, box, value, muted=False):
    rr(d, box, 2, fill=(20, 22, 25), outline=EDGE, width=1)
    text(d, (box[0] + 8, (box[1] + box[3]) / 2), value, font("serif", 12), MUTED if muted else TEXT, "lm")


def settings_concept():
    W, H = 1100, 700
    img = gradient(W * S, H * S, (24, 26, 30), (11, 12, 14))
    d = ImageDraw.Draw(img)
    badge(d, "CONCEPT MOCKUP — NOT AN IN-GAME SCREENSHOT")
    x, y, w, h = 40, 62, 1020, 610
    rr(d, (x, y, x + w, y + h), 8, fill=(18, 20, 23), outline=EDGE, width=2)
    rr(d, (x + 8, y + 8, x + w - 8, y + h - 8), 5, outline=(70, 58, 41), width=1)
    text(d, (x + 24, y + 22), "ForeverNotices", font("bold", 24), GOLD)
    text(d, (x + 24, y + 52), "Personal aura reminders", font("serif", 12), MUTED)
    btn(d, (x + w - 104, y + 22, x + w - 24, y + 52), "Close")
    line(d, [(x + 16, y + 72), (x + w - 16, y + 72)], EDGE, 1)
    text(d, (x + 24, y + 82), "1 active  |  0 unavailable", font("serif", 12), MUTED)
    # Top bar
    bx0, by0 = x + 16, y + 104
    rr(d, (bx0, by0, bx0 + 988, by0 + 42), 4, fill=PANEL2, outline=EDGE, width=1)
    for i, (label, checked) in enumerate([("Monitoring", True), ("Sound", True), ("Quiet in combat", False), ("Minimap", True), ("Lock alerts", True)]):
        checkbox(d, bx0 + 14 + i * 150, by0 + 13, label, checked)
    btn(d, (bx0 + 774, by0 + 8, bx0 + 870, by0 + 36), "Preview")
    btn(d, (bx0 + 880, by0 + 8, bx0 + 978, by0 + 36), "Reset HUD")
    # Left list
    lx, ly, lw, lh = x + 16, y + 158, 330, 420
    rr(d, (lx, ly, lx + lw, ly + lh), 4, fill=PANEL2, outline=EDGE, width=1)
    text(d, (lx + 14, ly + 14), "Alert rules", font("bold", 15), GOLD)
    btn(d, (lx + 208, ly + 8, lx + 318, ly + 36), "+ New rule")
    field(d, (lx + 14, ly + 42, lx + 316, ly + 70), "Search rules", True)
    rows = [
        ("Rallying Cry of the Dragonslayer", "Present  /  ALL  /  OK", False),
        ("Aspect of the Hawk", "Missing  /  HUNTER  /  Alert", True),
        ("Demon Armor", "Missing  /  WARLOCK  /  Pending", False),
        ("Demon Skin", "Missing  /  WARLOCK  /  Pending", False),
        ("Frost Armor", "Missing  /  MAGE  /  Pending", False),
        ("Arcane Intellect", "Missing  /  MAGE  /  Pending", False),
    ]
    for i, (name, detail, sel) in enumerate(rows):
        ry = ly + 80 + i * 48
        rr(d, (lx + 10, ry, lx + 320, ry + 40), 3, fill=ACCENT_SEL if sel else (25, 27, 31), outline=EDGE if sel else None, width=1)
        text(d, (lx + 20, ry + 7), name, font("serif", 12), TEXT)
        text(d, (lx + 20, ry + 23), detail, font("serif", 10), RED if "Alert" in detail else MUTED)
    text(d, (lx + 14, ly + lh - 24), "12 of 12 rules", font("serif", 11), MUTED)
    # Right editor
    rx, ry, rw, rh = x + 362, y + 158, 642, 420
    rr(d, (rx, ry, rx + rw, ry + rh), 4, fill=PANEL2, outline=EDGE, width=1)
    text(d, (rx + 16, ry + 12), "Rule configuration", font("bold", 16), GOLD)
    text(d, (rx + 16, ry + 48), "Aura name or spell ID", font("serif", 11), MUTED)
    field(d, (rx + 16, ry + 66, rx + 284, ry + 94), "Aspect of the Hawk")
    btn(d, (rx + 296, ry + 66, rx + 430, ry + 94), "Spellbook")
    btn(d, (rx + 440, ry + 66, rx + 590, ry + 94), "Active auras")
    labels = [("Alert when", "Missing", 16), ("Monitor", "Player", 220), ("Aura type", "Buff", 388)]
    for label, val, dx in labels:
        text(d, (rx + dx, ry + 110), label, font("serif", 10), MUTED)
        field(d, (rx + dx, ry + 126, rx + dx + 170, ry + 152), val)
    labels2 = [("Character class", "HUNTER", 16), ("When to monitor", "Anywhere", 286)]
    for label, val, dx in labels2:
        text(d, (rx + dx, ry + 166), label, font("serif", 10), MUTED)
        field(d, (rx + dx, ry + 182, rx + dx + 256, ry + 210), val)
    text(d, (rx + 16, ry + 226), "Expiring threshold (seconds)", font("serif", 10), MUTED)
    field(d, (rx + 16, ry + 242, rx + 270, ry + 270), "60")
    text(d, (rx + 292, ry + 226), "Repeat interval (0 = once)", font("serif", 10), MUTED)
    field(d, (rx + 292, ry + 242, rx + 570, ry + 270), "0")
    text(d, (rx + 16, ry + 286), "Reminder message (optional)", font("serif", 10), MUTED)
    field(d, (rx + 16, ry + 302, rx + 610, ry + 330), "Your attack power aspect is missing.")
    checkbox(d, rx + 16, ry + 342, "Enabled", True)
    checkbox(d, rx + 168, ry + 342, "Sound", True)
    checkbox(d, rx + 310, ry + 342, "Chat message", False)
    text(d, (rx + 16, ry + 374), "Editing saved rule. Save to apply changes.", font("serif", 10), MUTED)
    btn(d, (rx + 16, ry + 384, rx + 128, ry + 412), "Delete rule")
    btn(d, (rx + 286, ry + 384, rx + 390, ry + 412), "Revert")
    btn(d, (rx + 470, ry + 384, rx + 606, ry + 412), "Save rule", True)
    text(d, (W / 2, 676), "Layout and palette illustration only; actual appearance depends on UI scale and LibForeverUI.", font("serif", 11), MUTED, "ma")
    save(img, "settings-concept.png")


if __name__ == "__main__":
    banner()
    notice_concept()
    settings_concept()
