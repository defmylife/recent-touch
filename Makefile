APP = build/RecentTouch.app
BIN = $(APP)/Contents/MacOS/RecentTouch

$(BIN): RecentTouch.swift Info.plist AppIcon.icns
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/
	cp AppIcon.icns $(APP)/Contents/Resources/
	swiftc -O RecentTouch.swift -o $(BIN)
	codesign --force --sign - $(APP)

run: $(BIN)
	open $(APP)

stop:
	pkill -x RecentTouch

clean:
	rm -rf build

.PHONY: run stop clean
