SWIFT_FILES ?= .
SHELL := /bin/bash

.PHONY: format lint check-documentation-examples test

format:
	mint run --no-install nicklockwood/SwiftFormat $(SWIFT_FILES) --config .swiftformat --quiet
	mint run --no-install realm/SwiftLint lint --config .swiftlint.yml --fix --quiet --force-exclude $(SWIFT_FILES)

lint:
	mint run --no-install realm/SwiftLint lint --config .swiftlint.yml --quiet --force-exclude $(SWIFT_FILES)

check-documentation-examples:
	bash Scripts/check-documentation-examples.sh

test:
	set -o pipefail && swift test | mint run --no-install cpisciotta/xcbeautify -q
