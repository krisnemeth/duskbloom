.PHONY: run app zip dmg install uninstall clean

run:            ## Build and run from source (debug)
	swift run

app:            ## Build dist/Lull.app
	./scripts/build.sh

zip:            ## Build dist/Lull.zip for a release
	./scripts/build.sh --zip

dmg: app        ## Build dist/Lull.dmg, the drag-to-Applications installer
	./scripts/dmg.sh

install: app    ## Build and install to /Applications
	-pkill -x Lull
	rm -rf /Applications/Lull.app
	ditto dist/Lull.app /Applications/Lull.app
	open /Applications/Lull.app

uninstall:
	-pkill -x Lull
	rm -rf /Applications/Lull.app ~/Applications/Lull.app
	defaults delete com.krisnemeth.lull 2>/dev/null || true

clean:
	rm -rf .build dist
