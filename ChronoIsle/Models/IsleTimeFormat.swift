import Foundation

public enum IsleTimeFormat {
    /// 倒數顯示：未滿一小時 `mm:ss`，超過一小時 `h:mm:ss`（避免長鎖定顯示成 720:00）。
    public static func countdown(_ seconds: Int) -> String {
        let s = max(0, seconds)
        if s >= 3600 {
            return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
        }
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
