"""M22: download the CC0 ambientCG texture sets (PLAN.md M22) and copy the maps Roblox uses
into assets/textures/<material>_<map>.jpg. Stdlib only.
Usage: python -I fetch_textures.py <scratch folder for the zips>   (never the repo)
"""
import os
import struct
import sys
import urllib.request
import zipfile

SETS = {"Grass": "Grass004", "WoodPlanks": "Planks037A", "Wood": "Bark014", "Brick": "Bricks105",
        "Sandstone": "Rock063", "Cobblestone": "PavingStones150", "Fabric": "Fabric086",
        "Slate": "Rock058", "Basalt": "Rock035", "Granite": "Granite002A", "Glacier": "Ice002",
        "Ice": "Ice003", "Marble": "Marble012", "Metal": "Metal049A",
        "Limestone": "Tiles143", "LeafyGrass": "Grass001", "Pebble": "Gravel023"}
MAPS = {"Color": "color", "NormalGL": "normal", "Roughness": "roughness", "Metalness": "metalness"}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures")


def jpeg_size(data):
    assert data[:2] == b"\xff\xd8", "not a JPEG"
    i = 2
    while i < len(data):
        marker, length = data[i + 1], struct.unpack(">H", data[i + 2:i + 4])[0]
        if marker in (0xC0, 0xC1, 0xC2):
            h, w = struct.unpack(">HH", data[i + 5:i + 9])
            return w, h
        i += 2 + length
    raise AssertionError("no JPEG size")


def main():
    zips = sys.argv[1]
    assert not os.path.abspath(zips).startswith(os.path.abspath(os.path.join(OUT, "..", ".."))), "zips go outside the repo"
    os.makedirs(zips, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for material, asset in SETS.items():
        path = os.path.join(zips, asset + ".zip")
        if not os.path.exists(path):
            url = f"https://ambientcg.com/get?file={asset}_1K-JPG.zip"
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})  # the default agent gets 403
            open(path, "wb").write(urllib.request.urlopen(req).read())
        z = zipfile.ZipFile(path)
        wrote = []
        for key, short in MAPS.items():
            name = f"{asset}_1K-JPG_{key}.jpg"
            if name in z.namelist():
                data = z.read(name)
                w, h = jpeg_size(data)
                assert max(w, h) == 1024 and w & (w - 1) == 0 and h & (h - 1) == 0, (name, w, h)
                out = os.path.join(OUT, f"{material.lower()}_{short}.jpg")
                open(out, "wb").write(data)
                wrote.append(short)
        assert {"color", "normal", "roughness"} <= set(wrote), (asset, wrote)
        print(f"{material:12} {asset:16} {' '.join(wrote)}")
    print(f"[Textures] {len(SETS)} sets")


if __name__ == "__main__":
    main()
