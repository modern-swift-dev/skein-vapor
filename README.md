# SkeinVapor

Skein integration for Vapor 4 applications on macOS 15 and Linux.

This package contains the Vapor adapter extracted from Skein. It preserves application-level resolution, request scopes, request injection, and asynchronous resource cleanup.

## Installation

Add this repository as a Swift package dependency, then add its product to your application target:

```swift
.product(name: "SkeinVapor", package: "skein-vapor")
```

SkeinVapor depends on [Skein](https://github.com/modern-swift-dev/skein-swift) 1.2.0 or later and pins Vapor 4.122.4. It requires Swift 6.4 and uses the Swift 6 language mode. Applications importing Skein directly should also declare its package and product dependency.

See the [integration guide](Sources/SkeinVapor/SkeinVapor.docc/VaporIntegration.md) for configuration, resolution, request scope behavior, and shutdown requirements.

## Development

Install the tools in Mintfile with `mint bootstrap`, then run:

```sh
make format
make lint
make test
```

Build the DocC catalog with `swift package generate-documentation --target SkeinVapor`.
