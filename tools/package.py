"""Build the release: dist/BetterMoPFrames/ (staged) and dist/BetterMoPFrames-<version>.zip.

Only what the client needs is packed: the TOC and every file it lists, Media/, and the licence texts.
Dev/ files are dropped from the packed TOC. Only git-tracked files are ever packed.

    python tools/package.py [--tag 0.0.1]    # --tag fails unless it equals the TOC's ## Version
"""
import argparse
import pathlib
import re
import shutil
import subprocess
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
NAME = "BetterMoPFrames"
TOC = NAME + ".toc"
DEV = "Dev/"


def tracked():
    out = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, check=True, capture_output=True).stdout
    return {f for f in out.decode("utf-8").split("\0") if f}


def is_dev(line):
    return line.replace("\\", "/").startswith(DEV)


def select(toc_lines, files):
    listed = [l.replace("\\", "/") for l in toc_lines if l and not l.startswith("#") and not is_dev(l)]
    missing = [f for f in listed if f not in files]
    if missing:
        sys.exit("in the TOC but not tracked by git (check upper/lower case): " + ", ".join(missing))
    extra = [f for f in files if f == "LICENSE" or f.startswith(("Media/", "Licenses/")) or re.fullmatch(r"Libs/.+/LICENSE", f)]
    return sorted(set(listed) | set(extra))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", help="release tag; must equal the TOC version")
    args = ap.parse_args()

    lines = [l.strip() for l in (ROOT / TOC).read_text(encoding="utf-8").splitlines()]
    version = next((l.split(":", 1)[1].strip() for l in lines if l.startswith("## Version:")), None)
    if not version:
        sys.exit("no ## Version in " + TOC)
    if args.tag and args.tag != version:
        sys.exit(f"tag {args.tag} does not match ## Version: {version} in {TOC}")

    chosen = select(lines, tracked())
    dist = ROOT / "dist"
    stage = dist / NAME
    if stage.exists():
        shutil.rmtree(stage)
    for f in chosen:
        target = stage / f
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / f, target)
    packed_toc = "\r\n".join(l for l in lines if not is_dev(l)) + "\r\n"
    (stage / TOC).write_bytes(packed_toc.encode("utf-8"))

    archive = dist / f"{NAME}-{version}.zip"
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f in sorted(chosen + [TOC]):
            z.write(stage / f, f"{NAME}/{f}")
    print(f"{archive.relative_to(ROOT).as_posix()}: {len(chosen) + 1} files, {archive.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
