import Foundation
import UIKit

@MainActor
public enum InstalledAppScanner {
    public static func isInstalled(urlScheme: String) -> Bool {
        let trimmed = urlScheme.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let normalized = trimmed.contains("://") ? trimmed : "\(trimmed)://"
        guard let url = URL(string: normalized) else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    public static func scanInstalledPresetIDs(
        from presets: [MonitoredAppPreset] = MonitoredAppPreset.catalog
    ) -> Set<String> {
        var result = Set<String>()
        for preset in presets {
            if preset.id == "safari" {
                result.insert(preset.id)
                continue
            }
            if isInstalled(urlScheme: preset.urlScheme) {
                result.insert(preset.id)
            }
        }
        return result
    }
}
