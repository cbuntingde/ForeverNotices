import zipfile
from pathlib import Path
import hashlib
root = Path(__file__).resolve().parents[1]
source = root / "ForeverNotices"
toc = source / "ForeverNotices.toc"
lines = toc.read_text(encoding="ascii").splitlines()
version = next(line.split(":", 1)[1].strip() for line in lines if line.startswith("## Version:"))
files = [toc.name, "ForeverNoticesIcon.tga"] + [line.strip() for line in lines if line.strip() and not line.startswith("#")]
assert len(files) == len(set(files)) and all(Path(f).name == f for f in files)
assert all((source / f).is_file() for f in files)
assert "## IconTexture: Interface\\AddOns\\ForeverNotices\\ForeverNoticesIcon" in lines
assert set(files) == {p.name for p in source.iterdir() if p.is_file()}, "Unexpected runtime files"
out = root / "dist" / f"ForeverNotices-{version}.zip"
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(source / f, f"ForeverNotices/{f}")
with zipfile.ZipFile(out) as z:
    assert set(z.namelist()) == {f"ForeverNotices/{f}" for f in files}
    assert z.testzip() is None
    for f in files:
        assert hashlib.sha256(z.read(f"ForeverNotices/{f}")).digest() == hashlib.sha256((source / f).read_bytes()).digest()
print(f"Verified {out} ({out.stat().st_size} bytes)")

