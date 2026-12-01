import SwiftUI
import UIKit

/// 包装系统分享面板（UIActivityViewController），用于导出文件分享。
struct ShareSheet: UIViewControllerRepresentable {
    /// 待分享的条目（文件 URL、文本等）。
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
