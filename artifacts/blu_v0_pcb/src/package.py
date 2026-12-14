"""把 Gerber / 钻孔 / BOM / CPL / 制版说明打成下单压缩包。

输出 artifacts/blu_v0_pcb/dist/blu_v0_pcb_fab.zip
"""

from __future__ import annotations
import pathlib
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "dist" / "blu_v0_pcb_fab.zip"

INCLUDE = [
    "gerber",
    "assembly",
    "inspection/checklist.md",
    "fab_notes.md",
    "README.md",
]


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    n = 0
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        for item in INCLUDE:
            p = ROOT / item
            if not p.exists():
                print(f"  缺 {item}，跳过")
                continue
            files = sorted(p.rglob("*")) if p.is_dir() else [p]
            for f in files:
                if f.is_dir() or f.name == ".DS_Store":
                    continue
                z.write(f, f.relative_to(ROOT).as_posix())
                n += 1
    size = OUT.stat().st_size / 1024
    print(f"{OUT.relative_to(ROOT.parents[1])}  {n} 个文件  {size:.0f} KB")


if __name__ == "__main__":
    main()
