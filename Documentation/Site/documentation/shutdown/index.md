---
title: "Shut down and release resources"
description: "Close the services of a Vapor app with asyncShutdown(), and know the order in which they close."
group: Guides
order: 2
---

# Shut down and release resources

Use this guide when a service holds something that must be closed or written before the app stops, such as a connection or a buffer.

## Call asyncShutdown on every exit path

Skein closes its services when Vapor's `asyncShutdown()` runs. In your entry point, call it after success and after failure:

```swift
import Skein
import SkeinVapor
import Vapor

@main
enum Entrypoint {
    static func main() async throws {
        var environment = try Environment.detect()
        try LoggingSystem.bootstrap(from: &environment)
        let app = try await Application.make(environment)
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

## Release application services

Give the registration an `onClose` closure. `asyncShutdown()` waits for it:

```swift
actor EventBuffer {
    private var events: [String] = []

    func add(_ event: String) {
        events.append(event)
    }

    func flush() {
        for event in events {
            print(event)
        }
        events.removeAll()
    }
}

@Sendable func flushEvents(_ buffer: EventBuffer) async {
    await buffer.flush()
}

@MainActor let services = module {
    nonisolatedSingle(
        EventBuffer.self,
        onClose: flushEvents,
        provider: { _ in EventBuffer() }
    )
}

func configure(_ app: Application) async throws {
    try await app.skein.initialize {
        services
    }
}
```

When the service is an actor, pass a named function as above. Swift 6.4 can reject an inline closure there.

Request scopes that are still open close first. Then application services close, the newest first. A factory has no `onClose`, because Skein does not keep what it creates. See [async disposal](/docs/skein-swift/api/skein/documentation/skein/applicationsassistedfactoriesscopesanddisposal/).

Do not resolve services in an `onClose` closure: `app.skein.get()` throws a Skein `SkeinResolutionError` while Skein closes, and `SkeinVaporError.applicationNotInitialized` after the shutdown.

## Let running requests finish

Vapor stops its HTTP server at the end of `asyncShutdown()`, after Skein has closed. A request that still runs then loses its scope, and it fails when it resolves a service. A new request fails too. Stop the server first. It stops accepting requests and waits for the running ones, up to its [`shutdownTimeout`](https://api.vapor.codes/vapor/httpserver/configuration/):

```swift
func shutDown(_ app: Application) async throws {
    await app.server.shutdown()
    try await app.asyncShutdown()
}
```

Call this function in your entry point instead of `asyncShutdown()`.

## Order it with your lifecycle handlers

Vapor shuts its lifecycle handlers down in the reverse order of their registration, and `initialize` registers one that closes Skein. A handler that you register before `initialize` shuts down after Skein has closed. A handler that you register later shuts down before. So register what your `onClose` closures need before you call `initialize`:

```swift
struct LogSink: LifecycleHandler {
    func shutdownAsync(_ application: Application) async {
        application.logger.info("Log sink closed")
    }
}

func configureWithLogSink(_ app: Application) async throws {
    app.lifecycle.use(LogSink())
    try await app.skein.initialize {
        services
    }
}
```

Vapor clears `app.storage` after all lifecycle handlers, so your `onClose` closures can still read it.

## Do not use shutdown

Vapor's synchronous `shutdown()` can't wait for Skein. No `onClose` runs, and SkeinVapor logs a warning. On an app that you create with `Application.make`, Vapor 4.122.4 also stops a debug build with the assertion `ServeCommand did not shutdown before deinit`.

## When startup fails

If `initialize` fails, Skein first closes the services that it had already created. Then `initialize` throws, and you can call it again. Still call `asyncShutdown()`, so Vapor releases its own resources.

## See also

- [Use request scopes](/docs/skein-vapor/documentation/request-scopes/#release-a-service-when-the-request-ends): release a service after each request.
- [Disposal in Skein](/docs/skein-swift/api/skein/documentation/skein/applicationsassistedfactoriesscopesanddisposal/)
