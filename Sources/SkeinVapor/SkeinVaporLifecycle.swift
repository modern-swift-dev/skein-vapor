#if os(macOS) || os(Linux)
    import Skein
    import Vapor

    struct SkeinVaporLifecycle: LifecycleHandler {
        let application: SkeinApplication

        func shutdown(_ application: Application) {
            application.logger.warning(
                "Skein requires Vapor's asyncShutdown() for deterministic resource disposal."
            )
        }

        func shutdownAsync(_ application: Application) async {
            // Vapor stops its server after the lifecycle handlers, so running requests would lose their scope.
            await application.server.shutdown()
            await self.application.close()
        }
    }
#endif
