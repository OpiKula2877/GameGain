"""Vyrobí modely ze skriptů grafika/modely/*.sculta přes sculta-mcp a uloží je do assets/modely.

python grafika/postav.py [název ...] [--nahled slozka]
"""
import json
import pathlib
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).parent
SOURCES = HERE / "modely"
TARGET = HERE.parent / "assets" / "modely"
HOME = pathlib.Path.home()
SERVER = HOME / ".sculta" / "bin" / "sculta-mcp.exe"
ROOT = HOME / "Documents" / "Sculta"
WORK = "huliva"


class Sculta:
    def __init__(self):
        self.p = subprocess.Popen([str(SERVER), "--root", str(ROOT)], stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf8")
        self.id = 0
        self.request("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                    "clientInfo": {"name": "postav", "version": "1"}})
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def _send(self, message):
        self.p.stdin.write(json.dumps(message) + "\n")
        self.p.stdin.flush()

    def request(self, method, params):
        self.id += 1
        self._send({"jsonrpc": "2.0", "id": self.id, "method": method, "params": params})
        while line := self.p.stdout.readline():
            answer = json.loads(line)
            if answer.get("id") == self.id:
                return answer.get("result", answer.get("error"))
        raise SystemExit("sculta-mcp skončila")

    def tool(self, name, **arguments):
        r = self.request("tools/call", {"name": name, "arguments": arguments})
        text = "\n".join(c.get("text", "") for c in r.get("content", [])) if "content" in r else str(r)
        return not r.get("isError") and "content" in r, text


def main():
    args = sys.argv[1:]
    preview = None
    if "--nahled" in args:
        i = args.index("--nahled")
        preview = pathlib.Path(args[i + 1])
        preview.mkdir(parents=True, exist_ok=True)
        del args[i:i + 2]
    names = args or sorted(p.stem for p in SOURCES.glob("*.sculta") if not p.stem.startswith("_"))
    TARGET.mkdir(parents=True, exist_ok=True)
    (ROOT / WORK).mkdir(parents=True, exist_ok=True)
    common = (SOURCES / "_spolecne.sculta").read_text(encoding="utf8")
    sculta = Sculta()
    failed = 0
    for name in names:
        sculta.tool("tx", action="reset")
        code = common + (SOURCES / f"{name}.sculta").read_text(encoding="utf8")
        out = [f"{WORK}/{name}.glb"] + ([f"{WORK}/{name}.png"] if preview else [])
        ok, text = sculta.tool("eval", code=code, out=out, scene=True, inline=False, size=900, strict=True)
        glb = ROOT / WORK / f"{name}.glb"
        if not ok:
            failed += 1
            print(f"CHYBA {name}: {text[:1500]}")
            continue
        shutil.copy(glb, TARGET / glb.name)
        if preview:
            shutil.copy(ROOT / WORK / f"{name}.png", preview / f"{name}.png")
        print(f"{name}: {glb.stat().st_size // 1024} kB", *[l for l in text.splitlines() if "lint" in l or "WARN" in l][:4], sep="\n  ")
    sculta.p.stdin.close()
    sys.exit(1 if failed else 0)


main()
