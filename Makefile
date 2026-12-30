APP_NAME  := MiddleC
BUNDLE_ID ?= com.middlec.app
CONFIG    ?= debug
APP       := build/$(APP_NAME).app
ARGS      ?=
INSTALL_DIR ?= /Applications

# With Command Line Tools only (no Xcode), Swift Testing is installed but SwiftPM doesn't search its
# directory: add the framework and runtime search paths for tests. Has no effect when Xcode is selected.
DEVELOPER_DIR := $(shell xcode-select -p)
ifneq (,$(findstring CommandLineTools,$(DEVELOPER_DIR)))
  CLT_FRAMEWORKS := $(DEVELOPER_DIR)/Library/Developer/Frameworks
  CLT_LIBS       := $(DEVELOPER_DIR)/Library/Developer/usr/lib
  TEST_FLAGS := -Xswiftc -F -Xswiftc $(CLT_FRAMEWORKS) \
                -Xlinker -F -Xlinker $(CLT_FRAMEWORKS) \
                -Xlinker -rpath -Xlinker $(CLT_FRAMEWORKS) \
                -Xlinker -rpath -Xlinker $(CLT_LIBS)
endif

.PHONY: build run test clean bundle snapshot sound-check band-samples install

build:
	swift build -c $(CONFIG)

bundle: build
	scripts/bundle.sh $(CONFIG) $(BUNDLE_ID)

# Runs the binary inside the bundle directly (not `open`) so its output appears in this terminal.
# `make run ARGS=--debug` enables the fake input source.
run: bundle
	$(APP)/Contents/MacOS/$(APP_NAME) $(ARGS)

test:
	swift test $(TEST_FLAGS)

# Renders the custom-drawn views (staff, keyboard) in light and dark mode to build/snapshots/*.png.
# ONLY=songs draws just the sheets whose names begin with that.
snapshot: build
	$$(swift build -c $(CONFIG) --show-bin-path)/$(APP_NAME) --snapshot build/snapshots $(ONLY)

# Loads the built-in piano, every installed Audio Unit instrument and the MIDI virtual port; plays nothing.
sound-check: bundle
	$(APP)/Contents/MacOS/$(APP_NAME) --sound-check

# Every style of the band as a sound file in build/band/, to listen to.
band-samples: bundle
	$(APP)/Contents/MacOS/$(APP_NAME) --band-samples build/band

# Builds a release bundle and copies it to $(INSTALL_DIR) as "Middle C.app", replacing an older copy.
# Stats and settings live outside the bundle, so they carry over.
install:
	$(MAKE) bundle CONFIG=release
	rm -rf "$(INSTALL_DIR)/Middle C.app"
	ditto $(APP) "$(INSTALL_DIR)/Middle C.app"
	@echo "Installed $(INSTALL_DIR)/Middle C.app"

clean:
	swift package clean
	rm -rf build
