---
title: "SkeinVapor"
description: "Skein dependency injection for Vapor applications on macOS and Linux."
---

# SkeinVapor

Skein integration for Vapor 4 applications on macOS 15 and Linux. Use application-level resolution, request scopes, request injection, and asynchronous resource cleanup.

[Get started](/docs/skein-vapor/documentation/getting-started/) · [Integration guide](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/) · [API reference](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/) · [View on GitHub ↗](https://github.com/modern-swift-dev/skein-vapor)

## Installation

Add the [SkeinVapor package](https://github.com/modern-swift-dev/skein-vapor) as a Swift package dependency, then add its product to your application target:

```swift
.product(name: "SkeinVapor", package: "skein-vapor")
```

SkeinVapor depends on [Skein](/docs/skein-swift/) 1.2.0 or later and pins Vapor 4.122.4. It requires Swift 6.4 and uses the Swift 6 language mode. Applications importing Skein directly should also declare its package and product dependency.

## Vapor integration

Initialize `app.skein` during application configuration, then resolve services through `app.skein` or `request.skein`. Each request receives its own scope, which closes after the middleware and route handler return. Use Vapor's asynchronous application shutdown to await resource cleanup.

[Read the integration guide](/docs/skein-vapor/api/skein-vapor/documentation/skeinvapor/vaporintegration/) for configuration examples, resolution, request scope behavior, and shutdown requirements.
