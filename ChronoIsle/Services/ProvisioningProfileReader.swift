import Foundation

public struct ProvisioningProfileInfo: Equatable, Sendable {
    public let expirationDate: Date
    public let creationDate: Date?
    public let teamName: String?
    public let isFromEmbeddedProfile: Bool

    public init(
        expirationDate: Date,
        creationDate: Date?,
        teamName: String?,
        isFromEmbeddedProfile: Bool
    ) {
        self.expirationDate = expirationDate
        self.creationDate = creationDate
        self.teamName = teamName
        self.isFromEmbeddedProfile = isFromEmbeddedProfile
    }
}

public enum ProvisioningProfileReader {
    private static let plistStartMarker = Data("<plist".utf8)
    private static let plistEndMarker = Data("</plist>".utf8)

    public static func parseProfileData(_ data: Data) -> ProvisioningProfileInfo? {
        guard let startRange = data.range(of: plistStartMarker),
              let endRange = data.range(of: plistEndMarker, options: [], in: startRange.lowerBound..<data.endIndex) else {
            return nil
        }

        let plistData = Data(data[startRange.lowerBound..<endRange.upperBound])
        guard let plist = try? PropertyListSerialization.propertyList(
            from: plistData,
            options: [],
            format: nil
        ) as? [String: Any],
              let expirationDate = plist["ExpirationDate"] as? Date else {
            return nil
        }

        let creationDate = plist["CreationDate"] as? Date
        let teamName = plist["TeamName"] as? String
        return ProvisioningProfileInfo(
            expirationDate: expirationDate,
            creationDate: creationDate,
            teamName: teamName,
            isFromEmbeddedProfile: true
        )
    }

    public static func readEmbeddedProfile(bundle: Bundle = .main) -> ProvisioningProfileInfo? {
        guard let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return parseProfileData(data)
    }

    public static func resolveSignatureExpiration(
        fallbackLastSignedAt: Date,
        bundle: Bundle = .main
    ) -> ProvisioningProfileInfo {
        if let embedded = readEmbeddedProfile(bundle: bundle) {
            return embedded
        }
        return ProvisioningProfileInfo(
            expirationDate: fallbackLastSignedAt.addingTimeInterval(7 * 24 * 3600),
            creationDate: fallbackLastSignedAt,
            teamName: nil,
            isFromEmbeddedProfile: false
        )
    }

    public static func daysRemaining(until expirationDate: Date, now: Date = Date()) -> Int {
        let seconds = expirationDate.timeIntervalSince(now)
        return max(0, Int(ceil(seconds / (24 * 3600))))
    }
}
