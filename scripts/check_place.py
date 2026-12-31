"""Match the scripts in a Rojo XML place against the production Luau tree."""

from pathlib import Path
import sys
import xml.etree.ElementTree as ET


MOUNTS = {
    "src/server": "ServerScriptService/Server",
    "src/client": "StarterPlayer/StarterPlayerScripts/Client",
    "src/shared": "ReplicatedStorage/Shared",
}
SUFFIXES = {
    ".server.luau": "Script",
    ".client.luau": "LocalScript",
    ".luau": "ModuleScript",
}


def production_scripts():
    # Discover new modules automatically, but still fail if an entry point
    # disappears from both the source tree and the generated place.
    for entry in ("server/Main.server.luau", "client/Main.client.luau", "shared/Project.luau"):
        if not (Path("src") / entry).is_file():
            raise SystemExit(f"Missing required source: src/{entry}")

    expected = {}
    for folder, mount in MOUNTS.items():
        for source in sorted(Path(folder).rglob("*.luau")):
            if not source.is_file():
                continue
            relative = source.relative_to(folder)
            suffix = next(ext for ext in SUFFIXES if source.name.endswith(ext))
            name = source.name[:-len(suffix)]
            if name.endswith((".spec", ".test")) or "tests" in relative.parts[:-1]:
                raise SystemExit(f"Keep test scripts outside the production tree: {source}")
            # Rojo maps init scripts to the containing instance itself.
            target = Path(mount) / relative.parent
            path = (target if name == "init" else target / name).as_posix()
            if path in expected:
                raise SystemExit(f"{path}: conflicting sources {expected[path][1]} and {source}")
            expected[path] = SUFFIXES[suffix], source
    return expected


def find_instance(root, path):
    node = root
    for name in path.split("/"):
        matches = [
            child for child in node.findall("Item")
            if child.findtext("Properties/string[@name='Name']") == name
        ]
        if len(matches) != 1:
            raise SystemExit(f"{path}: expected one {name}, found {len(matches)}")
        node = matches[0]
    return node


def check(place):
    root = ET.parse(place).getroot()
    checked = set()
    for path, (kind, source) in production_scripts().items():
        item = find_instance(root, path)
        if item.get("class") != kind:
            raise SystemExit(f"{path}: expected {kind}, got {item.get('class')}")
        code = item.findall("Properties/*[@name='Source']")
        if len(code) != 1 or (code[0].text or "") != source.read_text(encoding="utf-8"):
            raise SystemExit(f"{path}: source differs from {source}")
        checked.add(item)
        print(f"OK {kind} {path}")

    # Check the reverse direction too, including scripts outside our mounts.
    for item in root.iter("Item"):
        if item.get("class") in SUFFIXES.values() and item not in checked:
            name = item.findtext("Properties/string[@name='Name']")
            raise SystemExit(f"Unexpected {item.get('class')} in production build: {name}")


if __name__ == "__main__":
    check(sys.argv[1])
