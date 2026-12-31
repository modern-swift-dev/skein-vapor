---
title: "SkeinVapor"
description: "Build the services of a Vapor app with Skein, give each request its own, and release them at shutdown."
---

<a id="skeinvapor"></a>

A Vapor app has services that live as long as the app, and others that belong to one request. With Vapor alone, you store each of them yourself, pass each dependency along, and clean them up.

SkeinVapor connects [Skein](/docs/skein-swift/), a dependency injection library, to Vapor. You register your services once. Routes and middleware ask `request.skein` for them. Each request gets its own scope, and `asyncShutdown()` releases what the app holds.

<a id="vapor-integration"></a>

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

    app.get("hello", ":name") { request async throws -> String in
        let greeter: Greeter = try request.skein.get()
        return greeter.greet(try request.parameters.require("name"))
    }
}
```

<a id="installation"></a>

## When not to use it

- **You need another Vapor version.** SkeinVapor requires exactly Vapor 4.122.4. Swift Package Manager can't resolve an app that asks for a different version.
- **You have a few app-wide values.** Vapor's `app.storage` is enough for them.
- **You need a scope that is not a request.** SkeinVapor creates one scope for each request. It can't create a scope for a WebSocket connection or a background job.
- **You don't write a Vapor server.** Use [Skein](/docs/skein-swift/) alone.

## Compared with Vapor's storage and services

| | Vapor storage and services | SkeinVapor |
| --- | --- | --- |
| Register a value | A `StorageKey` and an extension for each type | One line in a Skein module |
| Dependencies between services | You pass them yourself | A registration asks for what it needs |
| One value per request | You put it in `request.storage`, for example from a middleware | Register it in `VaporRequestScope` |
| Cleanup when a request ends | Nothing runs on its own | [`onClose`](/docs/skein-vapor/documentation/request-scopes/#release-a-service-when-the-request-ends) |
| Cleanup at shutdown | `onShutdown` for each key, in no fixed order | [`onClose`](/docs/skein-vapor/documentation/shutdown/), newest service first |
| A missing registration | Storage returns `nil`. An unconfigured `Application.Service` stops the app | Resolution throws an error. [Startup validation](/docs/skein-vapor/documentation/getting-started/#check-services-at-startup) can find it earlier |

## Next steps

- [Get started](/docs/skein-vapor/documentation/getting-started/): add the packages and resolve a first service.
- [Use request scopes](/docs/skein-vapor/documentation/request-scopes/): give each request its own services.
- [Shut down and release resources](/docs/skein-vapor/documentation/shutdown/): close services in the right order.
- [Skein](/docs/skein-swift/): modules, lifetimes, qualifiers, and concurrency.
