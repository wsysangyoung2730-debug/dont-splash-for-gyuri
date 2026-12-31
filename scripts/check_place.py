"""Verify the Studio entry points in the actual Rojo XML build."""

from pathlib import Path
import sys
import xml.etree.ElementTree as ET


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
    expected = {
        "ServerScriptService/Server/Main": ("Script", "src/server/Main.server.luau"),
        "StarterPlayer/StarterPlayerScripts/Client/Main": ("LocalScript", "src/client/Main.client.luau"),
        "ReplicatedStorage/Shared/Project": ("ModuleScript", "src/shared/Project.luau"),
    }
    for path, (kind, source) in expected.items():
        item = find_instance(root, path)
        if item.get("class") != kind:
            raise SystemExit(f"{path}: expected {kind}, got {item.get('class')}")
        code = item.findtext("Properties/*[@name='Source']")
        if code != Path(source).read_text(encoding="utf-8"):
            raise SystemExit(f"{path}: source differs from {source}")
        print(f"OK {kind} {path}")


if __name__ == "__main__":
    check(sys.argv[1])
