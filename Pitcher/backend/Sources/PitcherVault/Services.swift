import Fluent
import Foundation
import Vapor

struct EncryptedAthleteKey: Sendable {
    var kmsKeyID: String
    var wrappedDataKey: Data
}

protocol VaultCryptoService: Sendable {
    func createAthleteKey(athleteID: UUID) -> EncryptedAthleteKey
}

struct StubVaultCryptoService: VaultCryptoService {
    func createAthleteKey(athleteID: UUID) -> EncryptedAthleteKey {
        EncryptedAthleteKey(
            kmsKeyID: "local-dev-kms/pitcher-athlete/\(athleteID.uuidString)",
            wrappedDataKey: Data(UUID().uuidString.utf8)
        )
    }
}

struct VaultCryptoServiceKey: StorageKey {
    typealias Value = VaultCryptoService
}

protocol ObjectStorageSigner: Sendable {
    func presignedUploadURL(objectKey: String, contentType: String) -> String
}

struct StubObjectStorageSigner: ObjectStorageSigner {
    func presignedUploadURL(objectKey: String, contentType: String) -> String {
        "https://object-storage.local/upload/\(objectKey)"
    }
}

struct ObjectStorageSignerKey: StorageKey {
    typealias Value = ObjectStorageSigner
}

extension Application {
    var vaultCrypto: VaultCryptoService {
        storage[VaultCryptoServiceKey.self] ?? StubVaultCryptoService()
    }

    var objectStorageSigner: ObjectStorageSigner {
        storage[ObjectStorageSignerKey.self] ?? StubObjectStorageSigner()
    }
}

extension Request {
    func guardianAccountID() throws -> UUID {
        if let header = headers.first(name: "X-Guardian-Account-ID"),
           let id = UUID(uuidString: header) {
            return id
        }
        if let bearer = headers.bearerAuthorization,
           bearer.token.hasPrefix("dev-"),
           let id = UUID(uuidString: String(bearer.token.dropFirst(4))) {
            return id
        }
        throw Abort(.unauthorized, reason: "Guardian authorization is required.")
    }

    func bearerToken() -> String? {
        headers.bearerAuthorization?.token
    }

    func requireGuardianAccess(to athleteID: UUID) async throws -> UUID {
        let guardianID = try guardianAccountID()
        guard try await AthleteModel.query(on: db)
            .filter(\.$id == athleteID)
            .filter(\.$guardianAccountID == guardianID)
            .first() != nil else {
            throw Abort(.forbidden, reason: "Guardian does not control this athlete.")
        }
        return guardianID
    }
}
