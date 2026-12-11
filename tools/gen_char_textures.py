"""Generate faction / tier colour variants of the CC0 KayKit palette textures.
Run from the project root:  python tools/gen_char_textures.py
Each rule maps a class of palette colours (by HSV) to a new hue/saturation and a value multiplier."""
from PIL import Image
import colorsys, os

SRC = "assets/characters/tex"

def cls(h, s, v):
    if 0.05 <= h <= 0.1 and 0.3 <= s <= 0.5 and v > 0.8: return "skin"
    if s > 0.5 and 0.36 <= h <= 0.53: return "green"
    if s > 0.5 and (h >= 0.94 or h <= 0.01): return "red"
    if 0.3 <= s <= 0.5 and 0.54 <= h <= 0.6: return "blue"
    if s < 0.2 and 0.5 <= h <= 0.6: return "steel"
    if s > 0.45 and 0.1 <= h <= 0.16: return "gold"
    if s > 0.5 and 0.03 <= h < 0.08 and v < 0.8: return "leather"
    if 0.05 <= s < 0.3 and 0.05 <= h <= 0.1 and v < 0.7: return "cloth"
    return "other"

# variant: (source, {class: (hue|None, sat|None, value_mult)})
VARIANTS = {
    "sgc":          ("rogue",     {"green": (0.2, 0.42, 0.62)}),
    "sgc_vet":      ("rogue",     {"green": (0.17, 0.48, 0.5), "leather": (0.07, 0.4, 0.55)}),
    "sgc_sf":       ("rogue",     {"green": (0.55, 0.12, 0.28), "leather": (0.6, 0.1, 0.3), "steel": (0.56, 0.08, 0.5)}),
    "sgc_eng":      ("rogue",     {"green": (0.12, 0.35, 0.62), "leather": (0.06, 0.45, 0.6)}),
    "sgc_heavy":    ("barbarian", {"blue": (0.2, 0.35, 0.55), "steel": (0.2, 0.2, 0.55), "cloth": (0.2, 0.3, 0.6), "leather": (0.07, 0.4, 0.5)}),
    "sgc_heavy_vet":("barbarian", {"blue": (0.55, 0.1, 0.35), "steel": (0.55, 0.08, 0.45), "cloth": (0.2, 0.25, 0.45), "leather": (0.07, 0.3, 0.4)}),
    "abydos":       ("rogue",     {"green": (0.11, 0.25, 1.25), "leather": (0.08, 0.4, 0.95)}),
    "abydos_b":     ("rogue",     {"green": (0.08, 0.35, 0.95), "leather": (0.06, 0.45, 0.7)}),
    "slave":        ("barbarian", {"blue": (0.08, 0.28, 0.75), "steel": (0.08, 0.22, 0.7), "leather": (0.07, 0.35, 0.7), "gold": (0.08, 0.3, 0.6)}),
    "slave_b":      ("barbarian", {"blue": (0.1, 0.22, 0.9), "steel": (0.09, 0.2, 0.75), "leather": (0.07, 0.3, 0.6), "gold": (0.08, 0.3, 0.6)}),
    "jaffa":        ("knight",    {"skin": (0.07, 0.5, 0.52), "red": (0.07, 0.45, 0.32), "steel": (0.58, 0.08, 0.75), "gold": (0.09, 0.62, 0.78), "leather": (0.06, 0.4, 0.5)}),
    "jaffa_vet":    ("knight",    {"skin": (0.07, 0.5, 0.52), "red": (0.99, 0.55, 0.4), "steel": (0.58, 0.08, 0.7), "gold": (0.1, 0.7, 0.9), "leather": (0.05, 0.4, 0.45)}),
    "jaffa_elite":  ("knight",    {"skin": (0.07, 0.5, 0.52), "red": (0.0, 0.0, 0.18), "steel": (0.1, 0.5, 0.75), "gold": (0.12, 0.78, 1.05), "leather": (0.0, 0.0, 0.25)}),
    "serpent":      ("knight",    {"red": (0.0, 0.0, 0.14), "steel": (0.6, 0.12, 0.42), "gold": (0.12, 0.8, 1.05), "leather": (0.0, 0.0, 0.2)}),
    "serpent_elite":("knight",    {"red": (0.98, 0.7, 0.35), "steel": (0.11, 0.6, 0.85), "gold": (0.12, 0.8, 1.1), "leather": (0.0, 0.0, 0.2)}),
    "serpent_honor":("knight",    {"red": (0.0, 0.0, 0.1), "steel": (0.12, 0.72, 1.0), "gold": (0.13, 0.5, 1.15), "leather": (0.12, 0.6, 0.6)}),
}

def main() -> None:
    cache = {}
    for name, (src, rules) in VARIANTS.items():
        if src not in cache:
            cache[src] = Image.open(os.path.join(SRC, src + "_texture.png")).convert("RGB")
        im = cache[src].copy()
        px = im.load()
        w, h = im.size
        for y in range(h):
            for x in range(w):
                r, g, b = px[x, y]
                hh, ss, vv = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                rule = rules.get(cls(hh, ss, vv))
                if rule is None:
                    continue
                nh, ns, vm = rule
                nr, ng, nb = colorsys.hsv_to_rgb(hh if nh is None else nh, ss if ns is None else ns, min(1.0, vv * vm))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255))
        im = im.resize((256, 256), Image.BILINEAR)
        im.save(os.path.join(SRC, name + ".png"))
        print("wrote", name)

if __name__ == "__main__":
    main()
