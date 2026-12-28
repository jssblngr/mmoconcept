"""One sheet for a whole suit of the Requited's armour (game/art/deep/harness_*), out of
the sheets each piece has for itself in game/art/worn, so that a suit nobody is in is
one draw. knights.gd lays the pieces' places on it the same way.

    python3 tools/penobay/deep_atlas.py
"""
from pathlib import Path
from PIL import Image

GAME = Path(__file__).resolve().parents[2]/"game"
PIECES = ["requited_chest","requited_legs","requited_boots","plate_gloves","plate_helm","sun_tabard"]
S = 512

for sheet,name in (("color","color.jpg"),("look","look.png")):
    out = Image.new("RGB",(S*3,S*2))
    for k,piece in enumerate(PIECES):
        out.paste(Image.open(GAME/"art/worn"/piece/name).convert("RGB").resize((S,S),Image.Resampling.LANCZOS),(k%3*S,k//3*S))
    to = GAME/"art/deep"/f"harness_{sheet}.jpg"
    out.save(to,quality=88)
    print(to.name,to.stat().st_size//1024,"KB")
