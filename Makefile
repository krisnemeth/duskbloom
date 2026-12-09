.PHONY: run app zip dmg install uninstall clean

run:            ## Build and run from source (debug)
	swift run

app:            ## Build dist/Duskbloom.app
	./scripts/build.sh

zip:            ## Build dist/Duskbloom.zip for a release
	./scripts/build.sh --zip

dmg: app        ## Build dist/Duskbloom.dmg, the drag-to-Applications installer
	./scripts/dmg.sh

install: app    ## Build and install to /Applications
	-pkill -x Duskbloom
	rm -rf /Applications/Duskbloom.app
	ditto dist/Duskbloom.app /Applications/Duskbloom.app
	open /Applications/Duskbloom.app

uninstall:
	-pkill -x Duskbloom
	rm -rf /Applications/Duskbloom.app ~/Applications/Duskbloom.app
	defaults delete com.krisnemeth.duskbloom 2>/dev/null || true

clean:
	rm -rf .build dist
