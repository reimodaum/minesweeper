PROJECT := Minesweeper.xcodeproj
SCHEME := Minesweeper
DERIVED := build
APP := $(DERIVED)/Build/Products/Release/Minesweeper.app

.PHONY: project build run test clean

project:
	xcodegen generate

build: project
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Release -derivedDataPath $(DERIVED) build

run: build
	open $(APP)

test: project
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug -derivedDataPath $(DERIVED) test

clean:
	rm -rf $(DERIVED)
