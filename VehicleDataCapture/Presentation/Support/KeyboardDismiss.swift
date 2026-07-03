import SwiftUI
import UIKit

/// Installs a window-wide tap recognizer that dismisses the keyboard when the user taps outside
/// a text field. It uses `cancelsTouchesInView = false` and ignores taps on controls / text inputs,
/// so buttons, the photo picker, and field focus keep working normally.
@MainActor
final class KeyboardDismissGesture: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismissGesture()

    private var isInstalled = false

    func install(on window: UIWindow) {
        guard !isInstalled else { return }
        isInstalled = true

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        window.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    // Ignore taps that land on a control or a text input so they handle their own tap.
    nonisolated func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is UIControl || current is UITextField || current is UITextView {
                return false
            }
            view = current.superview
        }
        return true
    }

    nonisolated func gestureRecognizer(_ gesture: UIGestureRecognizer,
                                       shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}

extension View {
    /// Dismiss the keyboard when tapping anywhere outside a text field.
    func dismissKeyboardOnTap() -> some View {
        onAppear {
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow }) else { return }
            KeyboardDismissGesture.shared.install(on: window)
        }
    }
}
