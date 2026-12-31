"""Build a throwaway Studio project with isolated tests, separate from the game."""
import json
import sys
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
    if "--coop" in sys.argv:
        project["name"] = "ObservatoryCoop"
        project["tree"]["ServerScriptService"]["Coop"] = {"$path": "../tests/coop/Coop.server.luau"}
        project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Monitor"] = {
            "$path": "../tests/coop/Monitor.client.luau"
        }
        target = "build/coop.project.json"
    else:
        project["name"] = "ObservatoryPlaytest"
        project["tree"]["ServerScriptService"]["StudioTests"] = {
            "$className": "Folder",
            "Round.spec": {"$path": "../tests/solo/Round.spec.luau"},
            "Playtest": {"$path": "../tests/solo/Playtest.server.luau"},
        }
        project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Crossing"] = {
            "$path": "../tests/solo/Crossing.client.luau"
        }
        target = "build/test.project.json"
    Path("build").mkdir(exist_ok=True)
    Path(target).write_text(json.dumps(project, indent=2), encoding="utf-8")
