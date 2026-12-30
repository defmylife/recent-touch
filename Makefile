APP = build/RecentTouch.app
BIN = $(APP)/Contents/MacOS/RecentTouch

$(BIN): RecentTouch.swift Info.plist
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/
	swiftc -O RecentTouch.swift -o $(BIN)
	codesign --force --sign - $(APP)

run: $(BIN)
	open $(APP)

stop:
	pkill -x RecentTouch

clean:
	rm -rf build

.PHONY: run stop clean
