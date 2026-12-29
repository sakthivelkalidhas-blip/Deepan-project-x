from pathlib import Path
import sys

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
bad = []
for path in Path("assets/world").glob("*.png"):
    with path.open("rb") as stream:
        if stream.read(8) != PNG_SIGNATURE:
            bad.append(str(path))
if bad:
    print("Missing or invalid Git LFS PNG assets:", file=sys.stderr)
    print("\n".join(bad), file=sys.stderr)
    sys.exit(1)
print("World PNG assets verified.")
