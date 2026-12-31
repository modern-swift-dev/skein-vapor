---
title: "Use request scopes"
description: "Give each Vapor request its own services, inject the Request, and release the services when the request ends."
group: Guides
order: 1
---

# Use request scopes

Use a request scope when a service keeps data for one request, or needs the current `Request`. [Scopes](/docs/skein-swift/api/skein/documentation/skein/applicationsassistedfactoriesscopesanddisposal/) are a Skein idea. SkeinVapor creates and closes one for each request.

## Register a request-scoped service

Register the service with `VaporRequestScope`. It can ask for the current `Request`, and for application services:

```swift
import Skein
import SkeinVapor
import Vapor

struct AuditLog: Sendable {
    func write(_ line: String, to logger: Logger) {
        logger.info("\(line)")
    }
}

struct RequestAudit: Sendable {
    let request: Request
    let log: AuditLog

    func record(_ action: String) {
        log.write("\(action) on \(request.url.path)", to: request.logger)
    }
}

@MainActor let auditServices = module {
    nonisolatedSingle(AuditLog.self) { _ in AuditLog() }
    nonisolatedScoped(RequestAudit.self, scope: VaporRequestScope.self) { resolver in
        RequestAudit(
            request: try resolver.nonisolatedGet(Request.self),
            log: try resolver.nonisolatedGet()
        )
    }
}
```

Pass the module to `app.skein.initialize`, next to your other modules:

```swift
@MainActor func configureAudit(_ app: Application, with services: Module) async throws {
    try await app.skein.initialize {
        services
        auditServices
    }
}
```

An application service can't depend on a request-scoped one.

## Resolve it in routes and middleware

Use `request.skein.get()`:

```swift
struct AuditMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        let audit: RequestAudit = try request.skein.get()
        audit.record("Received")
        return try await next.respond(to: request)
    }
}

func auditRoutes(_ app: Application) {
    app.grouped(AuditMiddleware()).post("orders") { request async throws -> HTTPStatus in
        let audit: RequestAudit = try request.skein.get()
        audit.record("Created an order")
        return .created
    }
}
```

The middleware and the route get the same `RequestAudit`. The next request gets a new one, even if it has the same request ID.

## Release a service when the request ends

Give the registration an `onClose` closure:

```swift
final class RequestTimer: Sendable {
    private let start = ContinuousClock.now

    func report() {
        print("Time since the timer was first used: \(ContinuousClock.now - start)")
    }
}

@MainActor let timerServices = module {
    nonisolatedScoped(
        RequestTimer.self,
        scope: VaporRequestScope.self,
        onClose: { timer in timer.report() },
        provider: { _ in RequestTimer() }
    )
}
```

`onClose` runs after the route handler and the middleware return or throw. SkeinVapor waits for it before it passes the response on, so a slow `onClose` delays the response. Services close in the reverse order of their creation. A service that is never resolved in a request is not created, so it has nothing to close.

## Check request services at startup

A registration with a constructor shows Skein what it depends on. Mark it with `.root()`, and `initialize` [checks it at startup](/docs/skein-vapor/documentation/getting-started/#check-services-at-startup):

```swift
struct RequestUser: Sendable {
    let request: Request

    var name: String? {
        request.headers.first(name: "X-User")
    }
}

@MainActor let userServices = module {
    nonisolatedScoped(RequestUser.self, scope: VaporRequestScope.self, using: RequestUser.init)
        .root()
}
```

## Know where the request scope exists

`initialize` puts the SkeinVapor middleware at the beginning of the middleware chain. Your middleware and routes run inside it, whether you add them before or after `initialize`. The scope does not exist in these places, and `request.skein` throws `SkeinVaporError.requestScopeUnavailable`:

| Code | What to do |
| --- | --- |
| A middleware that you add with `at: .beginning` after `initialize` | Add it before `initialize`, or without `at:` |
| Any middleware or route, if you assign `app.middleware` after `initialize` | Assign it before `initialize`. An assignment replaces the middleware of SkeinVapor |
| The callback of a streaming response body | Resolve application services before you return the response |
| A WebSocket handler | Use `app.skein` for application services |
| Code that has no request, such as a command or a job | Use `app.skein` for application services |

`app.skein` can't resolve a request-scoped service. It throws a Skein `SkeinResolutionError`.

A streaming body runs after the route handler has returned, when the scope is closed. Resolve an application service first, and don't use request-scoped services in the callback:

```swift
struct Exporter: Sendable {
    let rows = ["id,total\n", "1,20\n"]
}

@MainActor let exportServices = module {
    nonisolatedSingle(Exporter.self) { _ in Exporter() }
}

func exportRoutes(_ app: Application) {
    app.get("export") { request async throws -> Response in
        let exporter: Exporter = try request.skein.get()
        return Response(body: .init(managedAsyncStream: { writer in
            for row in exporter.rows {
                try await writer.writeBuffer(ByteBuffer(string: row))
            }
        }))
    }
}
```

## See also

- [Shut down and release resources](/docs/skein-vapor/documentation/shutdown/)
- [Vapor integration](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/): qualifiers, factories, and global actors.
