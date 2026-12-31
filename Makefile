PROJECT := default.project.json
PLACE := build/DontSplashForGyuri.rbxlx

.PHONY: build serve check format plugin

build:
	mkdir -p build
	rojo build $(PROJECT) -o $(PLACE)

serve:
	rojo serve $(PROJECT) --address 127.0.0.1

check: build
	python3 scripts/check_place.py $(PLACE)
	stylua --check src
	selene src

format:
	stylua src

plugin:
	rojo plugin install
