#!/usr/bin/env python3
"""Draws the twelve emotes (game/emotes.gd) for the keys on T: one style, all ours.

python3 tools/emote_icons.py     writes game/icons/own/emote-*.svg

Each is a figure in white lines on 512 x 512, like the rest of the icons. The game gives
them their colour (vellum.gd glyph).
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent/"game/icons/own"
SHEET = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><g fill="none" stroke="#ffffff" '
         'stroke-width="%d" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>\n')


def line(way, width=None):
    return f'<path d="{way}"' + (f' stroke-width="{width}"' if width else "") + "/>"


def head(x, y, r):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#ffffff" stroke="none"/>'


def solid(way):
    return f'<path d="{way}" fill="#ffffff" stroke="none"/>'


def bust(x):
    return solid(f"M{x-118} 484 C{x-118} 330 {x-70} 270 {x} 270 C{x+70} 270 {x+118} 330 {x+118} 484 Z")


FACE = '<circle cx="256" cy="256" r="196"/>'

# Each with how thick its lines are.
EMOTES = {
    "wave": (50, [
        head(206, 170, 70),
        bust(206),
        line("M290 330L396 268L378 120"),
        line("M440 62Q484 96 480 150", 26),
        line("M300 70Q318 44 346 34", 26),
    ]),
    "nod": (40, [
        head(206, 190, 72),
        bust(206),
        line("M360 96L412 148L464 96"),
        line("M360 186L412 238L464 186"),
    ]),
    "no": (40, [
        head(256, 190, 72),
        bust(256),
        line("M112 130L60 182L112 234"),
        line("M400 130L452 182L400 234"),
    ]),
    "laugh": (38, [
        FACE,
        line("M138 226L180 184L222 226"),
        line("M290 226L332 184L374 226"),
        solid("M142 278H370C370 350 322 392 256 392C190 392 142 350 142 278Z"),
    ]),
    "cheer": (48, [
        head(256, 132, 54),
        line("M256 236V330", 76),
        line("M236 224L140 166L118 48"),
        line("M276 224L372 166L394 48"),
        line("M240 340L192 474"),
        line("M272 340L320 474"),
    ]),
    "sit": (48, [
        head(178, 110, 56),
        line("M186 224L204 386", 76),
        line("M212 400L338 286L384 462"),
        line("M196 232L318 262", 38),
    ]),
    "bow": (48, [
        head(408, 252, 54),
        line("M188 236L306 194", 76),
        line("M168 262L176 474"),
        line("M196 262L240 474"),
        line("M314 206L300 322L218 306", 38),
    ]),
    "shrug": (44, [
        head(256, 128, 58),
        solid("M160 484C150 330 176 236 256 236C336 236 362 330 352 484Z"),
        line("M190 268L112 342L74 232"),
        line("M322 268L400 342L438 232"),
        line("M26 224L102 212", 34),
        line("M486 224L410 212", 34),
    ]),
    "point": (50, [
        head(150, 160, 66),
        solid("M44 484C44 330 86 262 150 262C214 262 256 330 256 484Z"),
        line("M186 300L384 246"),
        line("M384 246L484 222", 28),
        line("M390 276L414 272", 28),
    ]),
    "weep": (38, [
        FACE,
        line("M134 196Q178 234 222 196"),
        line("M290 196Q334 234 378 196"),
        line("M188 372Q256 306 324 372"),
        solid("M178 244C206 284 212 300 212 314A34 34 0 0 1 144 314C144 300 150 284 178 244Z"),
        solid("M334 244C362 284 368 300 368 314A34 34 0 0 1 300 314C300 300 306 284 334 244Z"),
    ]),
    "clap": (74, [
        line("M108 448L214 222"),
        line("M404 448L298 222"),
        line("M176 330L120 262", 44),
        line("M336 330L392 262", 44),
        line("M256 52V124", 30),
        line("M138 84L172 146", 30),
        line("M374 84L340 146", 30),
    ]),
    "dance": (46, [
        head(296, 98, 54),
        line("M284 206L252 318", 74),
        line("M292 200L394 170L412 50"),
        line("M268 204L160 238L214 322"),
        line("M254 332L288 478"),
        line("M240 330L136 372L84 284"),
    ]),
}

if __name__ == "__main__":
    for name, (width, parts) in EMOTES.items():
        (OUT/f"emote-{name}.svg").write_text(SHEET % (width, "".join(parts)))
