#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out/Payload
xcrun swiftc App/Engine.swift Tests/main.swift -o out/testEngine
./out/testEngine
xcodegen generate
xcodebuild -project CalculatorYou.xcodeproj -scheme CalculatorYou -configuration Release -destination 'generic/platform=iOS' -derivedDataPath "$PWD/out/Derived" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
rm -rf out/Payload/CalculatorYou.app
ditto out/Derived/Build/Products/Release-iphoneos/CalculatorYou.app out/Payload/CalculatorYou.app
cd out
rm -f CalculatorYou-unsigned.ipa
/usr/bin/zip -qry CalculatorYou-unsigned.ipa Payload
