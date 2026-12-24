---
title: "Getting started · SkeinVapor"
description: "Install SkeinVapor, configure Skein in a Vapor app, and resolve dependencies in a route."
---

# Getting started

SkeinVapor lets a Vapor app build its services with [Skein](/docs/skein-swift/documentation/). You register services once at startup, then ask for them in your routes. It runs on macOS 15 and Linux.

## Install

Add these packages to your `Package.swift`:

```swift
.package(url: "https://github.com/modern-swift-dev/skein-vapor.git", from: "{{version}}"),
.package(url: "https://github.com/modern-swift-dev/skein-swift.git", from: "1.2.0"),
.package(url: "https://github.com/vapor/vapor.git", exact: "4.122.4")
```

Then add the products to your app target:

```swift
.product(name: "SkeinVapor", package: "skein-vapor"),
.product(name: "Skein", package: "skein-swift"),
.product(name: "Vapor", package: "vapor")
```

SkeinVapor pins Vapor 4.122.4, so your app cannot use another Vapor version.

## Configure Skein

Services go in a module. Call `app.skein.initialize` once, while you configure the app and before it starts:

```swift
import Skein
import SkeinVapor
import Vapor

struct Greeter: Sendable {
    func greet(_ name: String) -> String {
        "Hello, \(name)!"
    }
}

@MainActor let services = module {
    nonisolatedSingle(Greeter.self) { _ in Greeter() }
}

func configure(_ app: Application) async throws {
    try await app.skein.initialize {
        services
    }
    try routes(app)
}
```

`nonisolatedSingle` creates one `Greeter` for the whole app. Use the `nonisolated...` registrations for services that request handlers resolve.

## Resolve in a route

Use `request.skein.get()` and give the result a type, so Skein knows what you want:

```swift
func routes(_ app: Application) throws {
    app.get("hello", ":name") { request async throws -> String in
        let greeter: Greeter = try request.skein.get()
        return greeter.greet(try request.parameters.require("name"))
    }
}
```

Outside a request, for example in a startup task, use `app.skein.get()` instead. It cannot resolve request-scoped services.

## Use a request scope

Some services should live for one request only, such as one that records what happened during it. Register them with `VaporRequestScope`. They can ask for the current `Request`:

```swift
struct RequestAudit: Sendable {
    let request: Request

    func record(_ action: String) {
        request.logger.info("\(action) on \(request.url.path)")
    }
}

@MainActor let requestServices = module {
    nonisolatedScoped(
        RequestAudit.self,
        scope: VaporRequestScope.self,
        onClose: { audit in audit.request.logger.debug("Request audit closed") },
        provider: { resolver in
            RequestAudit(request: try resolver.nonisolatedGet(Request.self))
        }
    )
}
```

Add the module at startup, next to `services`:

```swift
try await app.skein.initialize {
    services
    requestServices
}
```

In a route, resolve it the same way:

```swift
app.post("orders") { request async throws -> HTTPStatus in
    let audit: RequestAudit = try request.skein.get()
    audit.record("Created an order")
    return .created
}
```

Within one request you always get the same `RequestAudit`. The next request gets a new one. `onClose` runs after the route handler returns or throws. A streaming response body runs later, so it must not use request-scoped services.

## Shut down

Shut the app down with `asyncShutdown()`. Skein then closes its services and waits for their cleanup. The older `shutdown()` cannot do that. In your entry point, call it on the success and the failure path:

```swift
@main
enum Entrypoint {
    static func main() async throws {
        var env = try Environment.detect()
        try LoggingSystem.bootstrap(from: &env)
        let app = try await Application.make(env)
        do {
            try await configure(app)
            try await app.execute()
        } catch {
            try? await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }
}
```

## Next

The [integration guide](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/) covers validation, assisted and global-actor resolution, errors, and shutdown rules. The [API reference](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/) lists every symbol.
