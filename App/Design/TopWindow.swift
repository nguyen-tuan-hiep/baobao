import SwiftUI

/// Hosts `content` in a window of its own above the app's, so a celebration covers any open sheet (a sheet sits above
/// every overlay of the view that presents it). The window is hidden, letting touches through, unless `shown`.
struct TopWindow<Content: View>: UIViewRepresentable {
    let shown: Bool
    @ViewBuilder let content: Content

    final class Anchor: UIView {
        var window_: UIWindow?
        var host: UIHostingController<Content>?
        var pending: Content?
        var hide: DispatchWorkItem?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window_ == nil, let scene = window?.windowScene, let content = pending else { return }
            let host = UIHostingController(rootView: content)
            host.view.backgroundColor = .clear
            let w = UIWindow(windowScene: scene)
            w.windowLevel = .normal + 1
            w.backgroundColor = .clear
            w.rootViewController = host
            w.isHidden = true
            window_ = w
            self.host = host
        }
    }

    func makeUIView(context: Context) -> Anchor {
        let a = Anchor()
        a.isUserInteractionEnabled = false
        a.pending = content
        return a
    }

    func updateUIView(_ a: Anchor, context: Context) {
        a.pending = content
        a.host?.rootView = content
        a.hide?.cancel()
        if shown {
            // The writing pad's tools and the keyboard float over every window, and covered the card's button: put them away.
            if a.window_?.isHidden == true { DispatchQueue.main.async { [weak a] in a?.window?.endEditing(true) } }
            a.window_?.isHidden = false
            return
        }
        // Kept up a moment, so the content's own exit transition plays.
        let hide = DispatchWorkItem { [weak a] in a?.window_?.isHidden = true }
        a.hide = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: hide)
    }
}
