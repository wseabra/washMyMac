.PHONY: all build test app dmg run install clean

VERSION ?= 1.0.1

all: app

build:
	swift build

test:
	swift test

app:
	./scripts/build-app.sh

dmg: app
	./scripts/build-dmg.sh $(VERSION)

run: app
	open build/WashMyMac.app

install: app
	rm -rf /Applications/WashMyMac.app
	cp -R build/WashMyMac.app /Applications/WashMyMac.app
	@echo "Installed to /Applications/WashMyMac.app"

clean:
	rm -rf .build build
