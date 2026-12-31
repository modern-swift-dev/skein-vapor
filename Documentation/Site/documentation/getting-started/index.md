---
title: "Getting started"
description: "Install SkeinVapor, configure Skein in a Vapor app, and resolve a service in a route."
---

# Getting started

Add SkeinVapor to a Vapor app, register a service, and use it in a route.

## Install

SkeinVapor requires exactly Vapor 4.122.4. Your app can't use another Vapor version with it.

Add these packages to your `Package.swift`:

```swift title="Package.swift"
.package(url: "https://github.com/modern-swift-dev/skein-vapor.git", from: "{{version}}"),
.package(url: "https://github.com/modern-swift-dev/skein-swift.git", from: "1.2.0"),
.package(url: "https://github.com/vapor/vapor.git", exact: "4.122.4")
```

Then add the products to your app target:

```swift title="Package.swift"
.product(name: "SkeinVapor", package: "skein-vapor"),
.product(name: "Skein", package: "skein-swift"),
.product(name: "Vapor", package: "vapor")
```

## Register services

Services go in a Skein [module](/docs/skein-swift/api/skein/documentation/skein/modulesandprotocolbindings/):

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
```

`nonisolatedSingle` creates one `Greeter` for the whole app. Request handlers run concurrently, so register what they resolve with the `nonisolated...` functions. See [concurrency and isolation](/docs/skein-swift/api/skein/documentation/skein/concurrencyandlimitations/).

## Configure Skein

Call `app.skein.initialize` once, while you configure the app and before it starts:

```swift
func configure(_ app: Application) async throws {
    try await app.skein.initialize {
        services
    }
    routes(app)
}
```

It builds the Skein application and adds the middleware that creates a scope for each request.

## Resolve in a route

Use `request.skein.get()` and give the result a type, so Skein knows what you want:

```swift
func routes(_ app: Application) {
    app.get("hello", ":name") { request async throws -> String in
        let greeter: Greeter = try request.skein.get()
        return greeter.greet(try request.parameters.require("name"))
    }
}
```

Outside a request, for example in a startup task, use `app.skein.get()`. It can't resolve request-scoped services. Before `initialize` succeeds, it throws `SkeinVaporError.applicationNotInitialized`.

For qualifiers, factory arguments, and services on a global actor, see [resolve services](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/). If the argument type of a factory is a protocol, write that type in the call: `get(arguments: value as any Named)`.

## Check services at startup

`initialize` validates the [declared roots](/docs/skein-swift/api/skein/documentation/skein/lifecycleanderrors/) of your modules and creates the eager ones. It checks the roots and what they depend on, and nothing else. It can look only into registrations with a constructor, `using:`. A closure passes unchecked. Mark the services that your routes need, so a missing dependency stops the startup and not a request:

<!-- separate example -->
```swift
import Skein
import SkeinVapor
import Vapor

struct Clock: Sendable {}

struct Scheduler: Sendable {
    let clock: Clock
}

@MainActor let checkedServices = module {
    nonisolatedSingle(Clock.self) { _ in Clock() }
    nonisolatedSingle(Scheduler.self, using: Scheduler.init)
        .root()
}
```

Pass `validation: nil` to skip the check. Eager services are then created when they are first used, like the others:

```swift
func configureWithoutValidation(_ app: Application) async throws {
    try await app.skein.initialize(validation: nil) {
        checkedServices
    }
}
```

A second call to `initialize` throws `SkeinVaporError.applicationAlreadyInitialized`, also while the first call still runs. After a failed call, you can call it again.

## Use a request scope

A service can live for one request only, and it can use the current `Request`. See [use request scopes](/docs/skein-vapor/documentation/request-scopes/).

## Shut down

After `app.execute()` returns or throws, call `try await app.asyncShutdown()`. Skein then closes its services. See [shut down and release resources](/docs/skein-vapor/documentation/shutdown/).

## Next

- [Use request scopes](/docs/skein-vapor/documentation/request-scopes/)
- [Shut down and release resources](/docs/skein-vapor/documentation/shutdown/)
- [Vapor integration](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/)
- [API reference](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/)
