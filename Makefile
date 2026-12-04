.PHONY: run app zip install uninstall clean

run:            ## Build and run from source (debug)
	swift run

app:            ## Build dist/Drift.app
	./scripts/build.sh

zip:            ## Build dist/Drift.zip for a release
	./scripts/build.sh --zip

install: app    ## Build and install to /Applications
	-pkill -x Drift
	rm -rf /Applications/Drift.app
	ditto dist/Drift.app /Applications/Drift.app
	open /Applications/Drift.app

uninstall:
	-pkill -x Drift
	rm -rf /Applications/Drift.app ~/Applications/Drift.app
	defaults delete com.krisnemeth.drift 2>/dev/null || true

clean:
	rm -rf .build dist
