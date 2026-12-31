#!/usr/bin/env bash
# Compiles the Swift samples of the README, the guides and the DocC catalog against this checkout.
#
# The samples of a page form one library target, so a sample can use the declarations of the other
# samples on its page. Two comments, on a line above a sample, change that:
#
#   <!-- separate example -->        The next sample starts a new target.
#   <!-- not compiled: <reason> -->  The next sample is skipped.
#
# Samples with the title "Package.swift" are parts of a manifest and are skipped too.
set -euo pipefail

cd "$(dirname "$0")/.."
root="$PWD"
package="$root/.build/documentation-samples"
# The build folder of the package stays, so that Vapor is built only once.
rm -rf "$package/Sources"
mkdir -p "$package/Sources"

for page in README.md $(find Documentation/Site Sources -name '*.md' | sort); do
    name="$(tr -c 'A-Za-z0-9\n' '_' <<< "${page%.md}")"
    awk -v page="$page" -v prefix="$package/Sources/$name" '
        function start() { program = sprintf("%s_%d.swift", prefix, ++count) }
        # A sample that the rules below would miss must not pass unnoticed.
        function fail(message) { printf "%s:%d: error: %s\n", page, NR, message > "/dev/stderr"; exit 1 }
        BEGIN { start() }
        inside && /^```[ \t]*$/ { inside = 0; skip = 0; next }
        inside { if (!skip) print > program; next }
        /^<!-- separate example -->$/ { start(); next }
        /^<!-- not compiled: .+ -->$/ { skip = 1; next }
        /^```swift( title="[^"]+")?$/ {
            inside = 1
            if (/title="Package.swift"/) skip = 1
            if (!skip) printf "#sourceLocation(file: \"%s\", line: %d)\n", page, NR + 1 > program
            next
        }
        tolower($0) ~ /^[ \t]*```+[ \t]*swift/ { fail("write this fence as ```swift or ```swift title=\"…\", without indentation") }
        skip && NF { fail("expected the sample that is not compiled") }
        END { if (inside) fail("this fence has no end") }
    ' "$page"
done

targets=""
for program in "$package"/Sources/*.swift; do
    target="$(basename "$program" .swift)"
    mkdir "$package/Sources/$target"
    mv "$program" "$package/Sources/$target/Samples.swift"
    targets="$targets\"$target\", "
done

cat > "$package/Package.swift" <<MANIFEST
// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "DocumentationSamples",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(name: "skein-vapor", path: "$root"),
        // The package under test decides the versions.
        .package(url: "https://github.com/modern-swift-dev/skein-swift", from: "1.0.0"),
        .package(url: "https://github.com/vapor/vapor.git", from: "4.0.0")
    ],
    targets: [$targets].map {
        .target(
            name: \$0,
            dependencies: [
                .product(name: "SkeinVapor", package: "skein-vapor"),
                .product(name: "Skein", package: "skein-swift"),
                .product(name: "Vapor", package: "vapor")
            ],
            swiftSettings: [.treatAllWarnings(as: .error)]
        )
    }
)
MANIFEST
cp Package.resolved "$package/Package.resolved"

swift build --package-path "$package"
echo "Compiled the samples of $(find "$package/Sources" -name '*.swift' | wc -l | tr -d ' ') targets."
