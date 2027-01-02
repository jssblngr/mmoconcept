"""Tells Godot how to bring in the files of the new faces, as the painted figures' own are. Run before importing.

    python3 tools/looks/face_imports.py
"""
from pathlib import Path

A = Path(__file__).resolve().parents[2] / "game/art/painted"
SKIP = ("uid=", "path", "source_file", "dest_files")
IMAGE = '[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\n\n[params]\n\n'


def like(model, **change):
    out, inside = [], False
    for line in (A / (model + ".import")).read_text().splitlines():
        if line.startswith("metadata="):
            inside = True
        if not inside and not line.startswith(SKIP):
            key = line.split("=")[0]
            out.append("%s=%s" % (key, change[key]) if key in change else line)
        if line.startswith("}") or (inside and line.startswith("metadata=") and line.rstrip().endswith("}")):
            inside = False
    return "\n".join(out) + "\n"


def main():
    for f in sorted((A / "faces").iterdir()):
        n, to = f.name, f.with_name(f.name + ".import")
        if f.suffix == ".import" or to.exists() or f.suffix in (".json", ".res"):
            continue
        if n.endswith("_cut.png"):
            text = IMAGE
        elif n.endswith("_look.png"):
            text = like("human_m_look.png")
        elif n.endswith("_relief.jpg"):
            text = like("human_m_relief.jpg")
        elif n.endswith("_portraits.jpg"):
            text = like("human_m_color.jpg", **{"compress/mode": "0"})
        elif f.suffix == ".glb":
            text = like("human_m.glb")
        else:
            text = like("human_m_color.jpg")
        to.write_text(text)
        print(n)


if __name__ == "__main__":
    main()
