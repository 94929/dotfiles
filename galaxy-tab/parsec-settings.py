import json
from pathlib import Path
import sys
import tempfile

SETTINGS = {"encoder_bitrate": 30, "server_admin_mute": 0}


def write_changed(path, content):
    if path.exists() and path.read_bytes() == content:
        return
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            stream.write(content)
            stream.close()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def configure(directory):
    legacy = directory / "config.txt"
    modern = directory / "config.json"
    if any(path.is_symlink() or (path.exists() and not path.is_file())
           for path in (legacy, modern)):
        raise ValueError("Parsec config paths must be regular files")

    source = legacy.read_bytes() if legacy.exists() else b""
    keys = {key.encode() for key in SETTINGS}
    lines = [line for line in source.splitlines(keepends=True)
             if line.split(b"=", 1)[0].strip() not in keys or b"=" not in line]

    if modern.exists():
        document = json.loads(modern.read_bytes())
        if not (isinstance(document, list) and len(document) == 2
                and isinstance(document[0], str) and isinstance(document[1], dict)):
            raise ValueError("Unrecognized Parsec JSON settings layout")
        settings = document[1]
        changed = False
        for key, value in SETTINGS.items():
            entry = settings.setdefault(key, {})
            if not isinstance(entry, dict):
                raise ValueError(f"Unrecognized Parsec entry for {key}")
            if type(entry.get("value")) is not int or entry["value"] != value:
                entry["value"] = value
                changed = True
        if changed:
            write_changed(modern, (json.dumps(document, indent=2, ensure_ascii=False) + "\n").encode())
    else:
        if lines and not lines[-1].endswith(b"\n"):
            lines[-1] += b"\n"
        lines.extend(f"{key}={value}\n".encode() for key, value in SETTINGS.items())

    if lines or legacy.exists():
        write_changed(legacy, b"".join(lines))


if __name__ == "__main__":
    try:
        directory = Path(sys.argv[1])
        directory.mkdir(mode=0o700, exist_ok=True)
        configure(directory)
    except (OSError, ValueError) as error:
        # A malformed configuration may contain account data. Avoid printing it.
        sys.exit(f"Parsec settings need manual review ({type(error).__name__}).")
