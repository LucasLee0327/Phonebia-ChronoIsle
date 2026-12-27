import Foundation

public enum AppGroupContainer {
    public static let appGroupID = "group.com.phonebia.isle"
    public static let containerSubdirectory = "ChronoIsle"
    public static let stateFileName = "state_v1.json"

    public static func legacyBaseDirectory(fileManager: FileManager = .default) -> URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let dir = appSupport.appendingPathComponent(containerSubdirectory, isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func resolvedGroupContainerURL(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil
    ) -> URL? {
        let provider = groupURLProvider ?? { identifier in
            fileManager.containerURL(forSecurityApplicationGroupIdentifier: identifier)
        }
        if let url = provider(appGroupID) {
            return url
        }
        for candidate in AppGroupIdentifierResolver.embeddedAppGroups() {
            if let url = provider(candidate) {
                return url
            }
        }
        return nil
    }

    public static func isUsingAppGroup(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil
    ) -> Bool {
        resolvedGroupContainerURL(fileManager: fileManager, groupURLProvider: groupURLProvider) != nil
    }

    public static func sharedBaseDirectory(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil,
        legacyDirectoryOverride: URL? = nil
    ) -> URL {
        if let groupURL = resolvedGroupContainerURL(fileManager: fileManager, groupURLProvider: groupURLProvider) {
            let dir = groupURL.appendingPathComponent(containerSubdirectory, isDirectory: true)
            if !fileManager.fileExists(atPath: dir.path) {
                try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            return dir
        }
        if let legacyDirectoryOverride {
            if !fileManager.fileExists(atPath: legacyDirectoryOverride.path) {
                try? fileManager.createDirectory(at: legacyDirectoryOverride, withIntermediateDirectories: true)
            }
            return legacyDirectoryOverride
        }
        return legacyBaseDirectory(fileManager: fileManager)
    }

    public static func migrateLegacyFilesIfNeeded(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil,
        legacyDirectoryOverride: URL? = nil
    ) {
        guard let groupURL = resolvedGroupContainerURL(
            fileManager: fileManager,
            groupURLProvider: groupURLProvider
        ) else {
            return
        }

        let legacyDir = legacyDirectoryOverride ?? legacyBaseDirectory(fileManager: fileManager)
        let targetDir = groupURL.appendingPathComponent(containerSubdirectory, isDirectory: true)

        if legacyDir.standardizedFileURL == targetDir.standardizedFileURL {
            return
        }

        if !fileManager.fileExists(atPath: targetDir.path) {
            try? fileManager.createDirectory(at: targetDir, withIntermediateDirectories: true)
        }

        let legacyStateURL = legacyDir.appendingPathComponent(stateFileName)
        let targetStateURL = targetDir.appendingPathComponent(stateFileName)
        if fileManager.fileExists(atPath: legacyStateURL.path),
           !fileManager.fileExists(atPath: targetStateURL.path) {
            try? fileManager.copyItem(at: legacyStateURL, to: targetStateURL)
        }

        for subdirName in ["CustomSounds", "CustomMedia"] {
            let legacySubdir = legacyDir.appendingPathComponent(subdirName, isDirectory: true)
            guard fileManager.fileExists(atPath: legacySubdir.path) else { continue }

            let targetSubdir = targetDir.appendingPathComponent(subdirName, isDirectory: true)
            if !fileManager.fileExists(atPath: targetSubdir.path) {
                try? fileManager.createDirectory(at: targetSubdir, withIntermediateDirectories: true)
            }

            guard let items = try? fileManager.contentsOfDirectory(
                at: legacySubdir,
                includingPropertiesForKeys: nil
            ) else {
                continue
            }

            for itemURL in items {
                let destination = targetSubdir.appendingPathComponent(itemURL.lastPathComponent)
                if !fileManager.fileExists(atPath: destination.path) {
                    try? fileManager.copyItem(at: itemURL, to: destination)
                }
            }
        }
    }

    public static func stateFileURL(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil,
        legacyDirectoryOverride: URL? = nil
    ) -> URL {
        migrateLegacyFilesIfNeeded(
            fileManager: fileManager,
            groupURLProvider: groupURLProvider,
            legacyDirectoryOverride: legacyDirectoryOverride
        )
        return sharedBaseDirectory(
            fileManager: fileManager,
            groupURLProvider: groupURLProvider,
            legacyDirectoryOverride: legacyDirectoryOverride
        ).appendingPathComponent(stateFileName)
    }

    public static func subdirectory(
        named name: String,
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil,
        legacyDirectoryOverride: URL? = nil
    ) -> URL {
        migrateLegacyFilesIfNeeded(
            fileManager: fileManager,
            groupURLProvider: groupURLProvider,
            legacyDirectoryOverride: legacyDirectoryOverride
        )
        let dir = sharedBaseDirectory(
            fileManager: fileManager,
            groupURLProvider: groupURLProvider,
            legacyDirectoryOverride: legacyDirectoryOverride
        ).appendingPathComponent(name, isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func sharedUserDefaults(
        fileManager: FileManager = .default,
        groupURLProvider: ((String) -> URL?)? = nil
    ) -> UserDefaults {
        let resolvedID = AppGroupIdentifierResolver.resolveGroupID(
            preferred: appGroupID,
            fileManager: fileManager,
            groupURLProvider: groupURLProvider
        )
        if isUsingAppGroup(fileManager: fileManager, groupURLProvider: groupURLProvider),
           let suite = UserDefaults(suiteName: resolvedID) {
            return suite
        }
        return .standard
    }
}
