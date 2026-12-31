# Use workspace tools first, including on macOS with GNU Make 3.81.
tool = $(if $(wildcard .tools/bin/$(1)),.tools/bin/$(1),$(1))
ROJO := $(call tool,rojo)
STYLUA := $(call tool,stylua)
SELENE := $(call tool,selene)
PROJECT := default.project.json
PLACE := build/DontSplashForGyuri.rbxlx

.PHONY: build serve check format plugin tools

build:
	mkdir -p build
	$(ROJO) build $(PROJECT) -o $(PLACE)
	$(ROJO) sourcemap $(PROJECT) --output sourcemap.json

serve:
	$(ROJO) serve $(PROJECT) --address 127.0.0.1

check: build
	python3 scripts/check_place.py $(PLACE)
	$(STYLUA) --check src tests
	$(SELENE) src tests

format:
	$(STYLUA) src tests

plugin:
	$(ROJO) plugin install

tools:
	bash scripts/install-tools.sh

.PHONY: playtest
playtest:
	python3 scripts/test_project.py
	$(ROJO) build build/test.project.json -o build/ObservatoryPlaytest.rbxlx
	$(ROJO) sourcemap build/test.project.json --output build/test-map.json

.PHONY: coop
coop:
	python3 scripts/test_project.py --coop
	$(ROJO) build build/coop.project.json -o build/ObservatoryCoop.rbxlx
	$(ROJO) sourcemap build/coop.project.json --output build/coop-map.json
