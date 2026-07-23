import Foundation

/// 将秒数格式化为 `mm:ss` 显示字符串。
/// - Parameter time: 时间间隔（秒）。
/// - Returns: 形如 "05:23" 的字符串。
func formatTime(_ time: TimeInterval) -> String {
    let totalSeconds = max(0, Int(time))
    let minutes = totalSeconds / 60
    let seconds = totalSeconds % 60
    return String(format: "%02d:%02d", minutes, seconds)
}
