"""Rough Luau structure check (no real parser on this machine) + builds Studio install commands.
Usage: python -I src/tools/check_luau.py <project root> <folder for the install commands>
Checks: block openers vs `end`/`until`, bracket balance. An `if` counts as a statement only
when it is the first word on its line (Luau if-expressions have no `end`).
"""
import os
import re
import sys

ROOT = sys.argv[1]
FILES = [
    "src/shared/Shared.luau",
    "src/server/GameServer.server.luau",
    "src/server/Data.luau",
    "src/server/Shop.luau",
    "src/server/Portals.luau",
    "src/server/Rewards.luau",
    "src/server/Pvp.luau",
    "src/client/WorldClient.client.luau",
    "src/client/HUDClient.client.luau",
    "src/tools/SetupPlace.luau",
    "src/tools/M2Check.luau",
    "src/tools/M3Check.luau",
    "src/tools/M4Check.luau",
    "src/tools/M5Check.luau",
    "src/tools/M6Check.luau",
    "src/tools/M7Check.luau",
    "src/tools/M8Check.luau",
    "src/tools/M9Check.luau",
    "src/tools/M10Check.luau",
    "src/tools/M11Check.luau",
    "src/tools/BuildM1Course.luau",
    "src/tools/BuildLevels.luau",
    "src/tools/BuildDecor.luau",
    "src/tools/M15Check.luau",
    "src/tools/M16Check.luau",
    "src/tools/M17Check.luau",
    "src/tools/M18Check.luau",
    "src/tools/M19Check.luau",
    "src/tools/M20Check.luau",
    "src/tools/M21Check.luau",
    "src/tools/M22Check.luau",
    "src/tools/M23Check.luau",
    "src/tools/M24Check.luau",
    "src/tools/M25Check.luau",
    "src/tools/M26Check.luau",
    "src/tools/M28Check.luau",
    "src/tools/M29Check.luau",
    "src/tools/M29DuoCheck.luau",
    "src/tools/M30Check.luau",
    "src/tools/M31Check.luau",
    "src/tools/M32Check.luau",
    "src/tools/M36Check.luau",
    "src/tools/M34Check.luau",
    "src/tools/M35Check.luau",
    "src/tools/BuildLobbyDecor.luau",
    "src/tools/M37Check.luau",
    "src/tools/M38Check.luau",
    "src/tools/M39Check.luau",
    "src/tools/M40Check.luau",
    "src/tools/M42Check.luau",
    "src/tools/M41Check.luau",
    "src/tools/M43Check.luau",
    "src/tools/M45Check.luau",
    "src/tools/M47Check.luau",
    "src/tools/M44Check.luau",
    "src/tools/M46Check.luau",
    "src/tools/M49Check.luau",
    "src/tools/M51Check.luau",
    "src/tools/InstallLanternMesh.luau",
    "src/tools/BuildTutorial.luau",
    "src/tools/M50Check.luau",
    "src/tools/M54Check.luau",
    "src/tools/M55Check.luau",
]
INSTALL = [  # file, service expression, class, name
    ("src/shared/Shared.luau", 'game:GetService("ReplicatedStorage")', "ModuleScript", "Shared"),
    ("src/server/GameServer.server.luau", 'game:GetService("ServerScriptService")', "Script", "GameServer"),
    ("src/server/Data.luau", 'game:GetService("ServerScriptService")', "ModuleScript", "Data"),
    ("src/server/Shop.luau", 'game:GetService("ServerScriptService")', "ModuleScript", "Shop"),
    ("src/server/Portals.luau", 'game:GetService("ServerScriptService")', "ModuleScript", "Portals"),
    ("src/server/Rewards.luau", 'game:GetService("ServerScriptService")', "ModuleScript", "Rewards"),
    ("src/server/Pvp.luau", 'game:GetService("ServerScriptService")', "ModuleScript", "Pvp"),
    ("src/client/WorldClient.client.luau", 'game:GetService("StarterPlayer").StarterPlayerScripts', "LocalScript", "WorldClient"),
    ("src/client/HUDClient.client.luau", 'game:GetService("StarterGui").HUD', "LocalScript", "HUDClient"),
]


def strip(src):
    """Blank out comments and strings, keeping newlines."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                end = src.find("]" + m.group(1) + "]", i)
                end = n if end < 0 else end + len(m.group(1)) + 2
                out.append(re.sub(r"[^\n]", " ", src[i:end]))
                i = end
            else:
                end = src.find("\n", i)
                i = n if end < 0 else end
        elif c in "\"'`":
            j = i + 1
            while j < n and src[j] != c and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            if j >= n or src[j] != c:
                raise SystemExit(f"unterminated string at offset {i}")
            out.append(" " * (j + 1 - i))
            i = j + 1
        else:
            m = re.match(r"\[(=*)\[", src[i:])
            if m and (c == "[") and (m.group(1) or src[i + 1] == "["):
                end = src.find("]" + m.group(1) + "]", i)
                if end < 0:
                    raise SystemExit(f"unterminated long string at offset {i}")
                end += len(m.group(1)) + 2
                out.append(re.sub(r"[^\n]", " ", src[i:end]))
                i = end
            else:
                out.append(c)
                i += 1
    return "".join(out)


def check(path):
    src = open(path, encoding="utf-8").read()
    code = strip(src)
    problems = []
    depth = 0
    stack = []
    for lineno, line in enumerate(code.split("\n"), 1):
        words = re.findall(r"[A-Za-z_][A-Za-z0-9_]*|[()\[\]{}]", line)
        for k, w in enumerate(words):
            if w in ("function", "do", "repeat") or (w == "if" and k == 0):
                depth += 1
            elif w in ("end", "until"):
                depth -= 1
                if depth < 0:
                    problems.append(f"line {lineno}: extra `{w}`")
                    depth = 0
            elif w in "([{":
                stack.append((w, lineno))
            elif w in ")]}":
                if not stack or "([{".index(stack[-1][0]) != ")]}".index(w):
                    problems.append(f"line {lineno}: unmatched `{w}`")
                else:
                    stack.pop()
    if depth:
        problems.append(f"{depth} block(s) never closed with `end`")
    for w, lineno in stack:
        problems.append(f"line {lineno}: `{w}` never closed")
    return src, problems


bad = 0
sources = {}
for rel in FILES:
    src, problems = check(os.path.join(ROOT, rel))
    sources[rel] = src
    print(("OK   " if not problems else "FAIL ") + rel + f"  ({src.count(chr(10))} lines)")
    for p in problems:
        bad += 1
        print("     " + p)
if bad:
    raise SystemExit(1)

outdir = sys.argv[2]
os.makedirs(outdir, exist_ok=True)
for rel, parent, cls, name in INSTALL:
    src = sources[rel]
    assert "]==]" not in src
    lines = src.count("\n")
    cmd = (
        f'local parent = {parent} local s = parent:FindFirstChild("{name}") or Instance.new("{cls}") '
        f's.Name = "{name}" s.Source = [==[\n{src}]==] s.Parent = parent '
        f'print("[Install] {name} ({cls}): " .. select(2, string.gsub(s.Source, "\\n", "")) .. " lines, expected {lines}")\n'
    )
    out = os.path.join(outdir, f"Install{name}.lua")
    open(out, "w", encoding="utf-8", newline="\n").write(cmd)
    print("wrote " + out)
