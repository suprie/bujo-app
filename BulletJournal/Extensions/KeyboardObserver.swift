import UIKit
import SwiftUI
import Combine

/// Observes keyboard height via NotificationCenter so views can inset their bottom padding.
final class KeyboardObserver: ObservableObject {
    @Published var height: CGFloat = 0

    private var cancellables = Set<AnyCancellable>()

    init() {
        let willShow = NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
        let willHide = NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)

        willShow
            .compactMap { $0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect }
            .map { $0.height }
            .assign(to: \.height, on: self)
            .store(in: &cancellables)

        willHide
            .map { _ in CGFloat(0) }
            .assign(to: \.height, on: self)
            .store(in: &cancellables)
    }
}
