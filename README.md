# SkeinVapor

SkeinVapor connects [Skein](https://github.com/modern-swift-dev/skein-swift), a dependency injection library, to Vapor 4. You register your services once, resolve them in routes and middleware, give each request its own scope, and release resources at shutdown.

**[Read the documentation](https://modern-swift-dev.github.io/docs/skein-vapor/)** for the guides and the API reference.

## Install

SkeinVapor requires exactly Vapor 4.122.4, so your app can't use another Vapor version. It requires Swift 6.4 and runs on macOS 15 and Linux.

```swift title="Package.swift"
.package(url: "https://github.com/modern-swift-dev/skein-vapor.git", from: "1.1.0"),
.package(url: "https://github.com/modern-swift-dev/skein-swift.git", from: "1.2.0"),
.package(url: "https://github.com/vapor/vapor.git", exact: "4.122.4")
```

```swift title="Package.swift"
.product(name: "SkeinVapor", package: "skein-vapor"),
.product(name: "Skein", package: "skein-swift"),
.product(name: "Vapor", package: "vapor")
```

## Use

```swift
import Skein
import SkeinVapor
import Vapor

struct Greeter: Sendable {
    func greet() -> String {
        "Hello!"
    }
}

@MainActor let services = module {
    nonisolatedSingle(Greeter.self) { _ in Greeter() }
}

func configure(_ app: Application) async throws {
    try await app.skein.initialize {
        services
    }

    app.get("hello") { request async throws -> String in
        let greeter: Greeter = try request.skein.get()
        return greeter.greet()
    }
}
```

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md). SkeinVapor is available under the [MIT license](LICENSE).
