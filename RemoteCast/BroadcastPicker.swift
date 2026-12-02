import SwiftUI
import ReplayKit

/// 封装 RPSystemBroadcastPickerView，进入时自动触发系统广播选择
struct BroadcastPicker: UIViewRepresentable {
    let preferredExtension: String
    var autoStart: Bool = true

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let view = RPSystemBroadcastPickerView()
        view.preferredExtension = preferredExtension
        view.showsMicrophoneButton = false

        if autoStart {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                tapButton(in: view)
            }
        }
        return view
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}

    private func tapButton(in view: UIView) {
        for subview in view.subviews {
            if let button = subview as? UIButton {
                button.sendActions(for: .touchUpInside)
                return
            }
            tapButton(in: subview)
        }
    }
}
