"""Build a throwaway Studio project with server-only tests, separate from the game."""
import json
from pathlib import Path


def relocate(node):
    if not isinstance(node, dict):
        return
    if "$path" in node:
        node["$path"] = "../" + node["$path"]
    for child in node.values():
        relocate(child)


if __name__ == "__main__":
    project = json.loads(Path("default.project.json").read_text(encoding="utf-8"))
    relocate(project["tree"])
    project["name"] = "ObservatoryPlaytest"
    project["tree"]["ServerScriptService"]["StudioTests"] = {"$path": "../tests/solo"}
    Path("build").mkdir(exist_ok=True)
    Path("build/test.project.json").write_text(json.dumps(project, indent=2), encoding="utf-8")
