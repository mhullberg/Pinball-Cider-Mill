#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -O -module-cache-path .build/cache Player/Mill.swift Player/Mechanics.swift Tests/main.swift -o .build/check
.build/check
