.DEFAULT_GOAL := build

FLAVOR ?= release
export FLAVOR VERSION

init:
	@echo You probably want to run "zig build" instead.
.PHONY: init

# Build an Apple Silicon app at zig-out/Ttyrex.app.
build:
	@test "$$(uname -s)" = Darwin && test "$$(uname -m)" = arm64 || \
		{ echo "The app build requires an Apple Silicon Mac." >&2; exit 1; }
	@set -eu; \
		case "$$FLAVOR" in \
			release) optimize=ReleaseFast ;; \
			debug) optimize=Debug ;; \
			*) echo "FLAVOR must be release or debug." >&2; exit 1 ;; \
		esac; \
		version=$$VERSION; \
		if test -z "$$version"; then \
			version=$$(git tag --points-at HEAD --sort=-version:refname | \
				sed -nE 's/^v((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))$$/\1/p' | head -n 1); \
		fi; \
		set --; \
		if test -n "$$version"; then set -- "-Dversion-string=$$version"; fi; \
		if test -f zig-out/.release-build; then unlink zig-out/.release-build; fi; \
		zig build -Doptimize="$$optimize" -Dtarget=aarch64-macos \
			-Dxcframework-target=native -Demit-macos-app=true "$$@"
.PHONY: build

# glad updates the GLAD loader. To use this, place the generated glad.zip
# in this directory next to the Makefile, remove vendor/glad and run this target.
#
# Generator: https://gen.glad.sh/
glad: vendor/glad
.PHONY: glad

vendor/glad: vendor/glad/include/glad/gl.h vendor/glad/include/glad/glad.h

vendor/glad/include/glad/gl.h: glad.zip
	rm -rf vendor/glad
	mkdir -p vendor/glad
	unzip glad.zip -dvendor/glad
	find vendor/glad -type f -exec touch '{}' +

vendor/glad/include/glad/glad.h: vendor/glad/include/glad/gl.h
	@echo "#include <glad/gl.h>" > $@

clean:
	rm -rf \
		zig-out .zig-cache \
		macos/build \
		macos/GhosttyKit.xcframework
.PHONY: clean
