.PHONY: build test check render test-oled test-tabs
build:
	./desk build

test:
	mkdir -p build
	$(CXX) -std=c++20 -Wall -Wextra -Werror tests/geometry.cpp -o build/geometry
	./build/geometry
	@set -e; for src in hypr/*.lua oled/*.lua; do luac -p "$$src"; done
	@set -e; tmp=$$(mktemp -d); trap 'rm -rf -- "$$tmp"' EXIT; \
	  mkdir -p "$$tmp/.local/state/omarchy-desk"; HOME="$$tmp" DESK_TEST_HOME="$$tmp" lua tests/windows.lua; \
	  mkdir -p "$$tmp/.config/omarchy-desk"; HOME="$$tmp" DESK_TEST_HOME="$$tmp" lua tests/titlebars.lua; \
	  mkdir -p "$$tmp/.local/share/omarchy-desk/pixel-shift"; HOME="$$tmp" lua tests/shift.lua
	lua tests/terminals.lua
	lua tests/media.lua
	python3 -m unittest discover -s tests -v
	python3 scripts/catalog-docs.py --check
	bash -n scripts/omarchy-hyprland-window-minimize
	bash -n scripts/post-update

check: test test-tabs
	./tests/integration stock
	./tests/modular

test-oled:
	./tests/shift-render
	QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input tests/tst_oled.qml

render:
	./tests/render

test-tabs:
	mkdir -p build
	$(CXX) -std=c++20 -Wall -Wextra -Werror tests/tab_strip.cpp -o build/tab-strip $$(pkg-config --cflags --libs pangocairo)
	./build/tab-strip
	QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input tests/tst_tabs.qml
