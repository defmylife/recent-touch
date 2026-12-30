APP = build/RecentTouch.app
BIN = $(APP)/Contents/MacOS/RecentTouch

$(BIN): RecentTouch.swift Info.plist AppIcon.icns
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/
	cp AppIcon.icns $(APP)/Contents/Resources/
	swiftc -O -target arm64-apple-macos14.0 RecentTouch.swift -o build/arm64
	swiftc -O -target x86_64-apple-macos14.0 RecentTouch.swift -o build/x86_64
	lipo -create build/arm64 build/x86_64 -output $(BIN)
	codesign --force --sign - $(APP)

run: $(BIN)
	open $(APP)

# the download for a GitHub release
zip: $(BIN)
	rm -f build/RecentTouch.zip
	ditto -c -k --norsrc --noextattr --keepParent $(APP) build/RecentTouch.zip

stop:
	pkill -x RecentTouch

clean:
	rm -rf build

.PHONY: run zip stop clean
