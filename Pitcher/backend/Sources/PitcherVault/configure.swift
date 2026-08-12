import Fluent
import FluentPostgresDriver
import FluentSQLiteDriver
import Vapor

public func configure(_ app: Application, useInMemorySQLite: Bool = false) throws {
    if useInMemorySQLite {
        app.databases.use(.sqlite(.memory), as: .sqlite)
    } else {
        app.databases.use(
            .postgres(
                configuration: SQLPostgresConfiguration(
                    hostname: Environment.get("DATABASE_HOST") ?? "localhost",
                    port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? 5432,
                    username: Environment.get("DATABASE_USERNAME") ?? "pitcher",
                    password: Environment.get("DATABASE_PASSWORD") ?? "pitcher",
                    database: Environment.get("DATABASE_NAME") ?? "pitcher_vault",
                    tls: .prefer(try .init(configuration: .clientDefault))
                )
            ),
            as: .psql
        )
    }

    app.migrations.add(CreateVaultTables())
    app.storage[VaultCryptoServiceKey.self] = StubVaultCryptoService()
    app.storage[ObjectStorageSignerKey.self] = StubObjectStorageSigner()
    try routes(app)
}
