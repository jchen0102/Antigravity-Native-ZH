#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc -module-cache-path "$PWD/build/SwiftCache" macos/handoff/Rules.swift tests/HandoffTests.swift -o build/HandoffTests
build/HandoffTests
