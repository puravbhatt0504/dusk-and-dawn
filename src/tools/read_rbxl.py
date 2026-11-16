"""Read a few facts straight out of a Roblox binary place file (.rbxl), no Studio needed.
Usage: python -I read_rbxl.py <file.rbxl>
Prints the file time, every class with its instance count for the ones we care about,
and Lighting.Technology (an enum number).
"""
import datetime
import os
import struct
import sys

path = sys.argv[1]
data = open(path, "rb").read()
assert data[:8] == b"<roblox!", "not a binary Roblox file"
print("saved:", datetime.datetime.fromtimestamp(os.path.getmtime(path)).isoformat(sep=" ", timespec="seconds"),
      " size:", len(data))


def lz4(src, size):
    out = bytearray()
    i = 0
    while i < len(src):
        token = src[i]; i += 1
        n = token >> 4
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        out += src[i:i + n]; i += n
        if i >= len(src): break
        offset = src[i] | (src[i + 1] << 8); i += 2
        n = token & 15
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        n += 4
        start = len(out) - offset
        for k in range(n):
            out.append(out[start + k])
    assert len(out) == size, (len(out), size)
    return bytes(out)


def chunks():
    pos = 32
    while pos < len(data):
        name = data[pos:pos + 4]
        clen, ulen = struct.unpack_from("<II", data, pos + 4)
        pos += 16
        if clen == 0:
            body = data[pos:pos + ulen]; pos += ulen
        else:
            raw = data[pos:pos + clen]; pos += clen
            if raw[:4] == b"\x28\xb5\x2f\xfd":
                from compression import zstd
                body = zstd.decompress(raw)
            else:
                body = lz4(raw, ulen)
        yield name, body
        if name == b"END\0":
            break


def string(body, pos):
    (n,) = struct.unpack_from("<I", body, pos)
    return body[pos + 4:pos + 4 + n].decode("utf-8", "replace"), pos + 4 + n


classes = {}
props = {}
for name, body in chunks():
    if name == b"INST":
        (cid,) = struct.unpack_from("<I", body, 0)
        cname, pos = string(body, 4)
        (count,) = struct.unpack_from("<I", body, pos + 1)
        classes[cid] = (cname, count)
    elif name == b"PROP":
        (cid,) = struct.unpack_from("<I", body, 0)
        pname, pos = string(body, 4)
        props.setdefault(cid, {})[pname] = (body[pos], body[pos + 1:])

WANT = ["Lighting", "Sky", "Atmosphere", "BloomEffect", "ColorCorrectionEffect", "RemoteEvent", "Sound",
        "ScreenGui", "Script", "LocalScript", "ModuleScript"]
by_name = {v[0]: (k, v[1]) for k, v in classes.items()}
for w in WANT:
    print(f"{w}: {by_name.get(w, (None, 0))[1]} instance(s)")

TECH = {0: "Legacy", 1: "Voxel", 2: "Compatibility", 3: "ShadowMap", 4: "Future", 5: "Unified"}
cid = by_name["Lighting"][0]
for pname in ("Technology", "LightingStyle", "PrioritizeLightingQuality"):
    if pname in props[cid]:
        type_id, raw = props[cid][pname]
        if type_id == 0x12:
            value = struct.unpack(">I", raw[:4])[0]
            print(f"Lighting.{pname}: enum value {value}" + (f" ({TECH.get(value, '?')})" if pname == "Technology" else ""))
        else:
            print(f"Lighting.{pname}: type 0x{type_id:02x}, raw {raw[:8].hex()}")
    else:
        print(f"Lighting.{pname}: not stored in the file")
print("Lighting properties stored:", ", ".join(sorted(props[cid])))


def strings(cid, pname):
    type_id, raw = props[cid][pname]
    out, pos = [], 0
    while pos < len(raw):
        s, pos = string(raw, pos)
        out.append(s)
    return out


for cname in ("Script", "LocalScript", "ModuleScript", "RemoteEvent", "Sound", "Sky"):
    if cname in by_name:
        print(f"{cname} names:", strings(by_name[cname][0], "Name"))
