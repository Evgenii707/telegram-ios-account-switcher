import UIKit
import Display
import TabBarUI

/// The departing controller stays live so the tab's spring can finish during
/// the slide. Only the arriving tab needs a snapshot.
final class AccountSwitchTransition: UIView {
    static let shrinkDuration: TimeInterval = 0.18
    private static let slideScale: CGFloat = 0.95
    private static let gapFraction: CGFloat = 0.06

    private let previous: ContainableController
    // Both cards inherit one transform throughout the slide.
    private let cards = UIView()
    private let outgoing = UIView()
    private let originalSize: CGSize
    private var waitingForAccount = true
    private var isShrinking = true
    private var pendingSlide: (() -> Void)?
    private var restoreHighlight: (() -> Void)?

    init?(from previous: ContainableController) {
        guard !UIAccessibility.isReduceMotionEnabled, let view = previous.view,
              let container = view.superview, view.window != nil, !view.bounds.isEmpty,
              UIApplication.shared.applicationState == .active else {
            return nil
        }
        self.previous = previous
        self.originalSize = view.bounds.size
        super.init(frame: view.frame)
        self.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.clipsToBounds = true
        self.backgroundColor = UIColor(red: 0.045, green: 0.061, blue: 0.075, alpha: 1.0)
        // Keep the lock screen and all window overlays above the cards.
        container.insertSubview(self, aboveSubview: view)
        self.cards.frame = self.bounds
        self.cards.isUserInteractionEnabled = false
        self.addSubview(self.cards)
        self.outgoing.frame = self.cards.bounds
        self.cards.addSubview(self.outgoing)
        self.outgoing.addSubview(view)
        view.frame = self.bounds
        self.outgoing.clipsToBounds = true
        self.outgoing.layer.cornerCurve = .continuous

        if let root = previous as? TelegramRootController, let tabs = root.rootTabController as? TabBarControllerImpl {
            self.restoreHighlight = tabs.highlightDoubleTapSource()
        }

        // The tab bar commits the double tap on release. Shrink while the new account loads.
        UIView.animate(withDuration: Self.shrinkDuration, delay: 0.0, options: [.curveEaseOut], animations: {
            self.outgoing.layer.cornerRadius = self.cardRadius
            self.cards.transform = CGAffineTransform(scaleX: Self.slideScale, y: Self.slideScale)
        }, completion: { [weak self] _ in
            guard let self else { return }
            self.isShrinking = false
            let slide = self.pendingSlide
            self.pendingSlide = nil
            slide?()
        })
        NotificationCenter.default.addObserver(self, selector: #selector(self.cancelTransition), name: UIApplication.willResignActiveNotification, object: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            if let self, self.waitingForAccount {
                self.cancelTransition()
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if self.bounds.size != self.originalSize {
            self.cancelTransition()
        }
    }

    @objc func cancelTransition() {
        self.pendingSlide = nil
        if self.waitingForAccount, let container = self.superview, self.previous.view.superview === self.outgoing {
            self.restoreHighlight?()
            container.insertSubview(self.previous.view, belowSubview: self)
            self.previous.view.frame = self.frame
        }
        self.removeFromSuperview()
    }

    private var cardRadius: CGFloat {
        return min(self.bounds.width * 0.14, 58.0)
    }

    func reveal(_ view: UIView, completion: @escaping () -> Void) {
        self.waitingForAccount = false
        // WindowContent detaches the old root when it installs the new one.
        self.outgoing.addSubview(self.previous.view)
        guard self.superview != nil, view.superview === self.superview, view.bounds.size == self.originalSize else {
            self.cancelTransition()
            completion()
            return
        }
        let slide = { [weak self, weak view] in
            guard let self, self.superview != nil else { return }
            guard let view, view.superview === self.superview,
                  let incoming = view.snapshotView(afterScreenUpdates: true) else {
                self.cancelTransition()
                completion()
                return
            }
            self.cards.addSubview(incoming)
            incoming.clipsToBounds = true
            incoming.layer.cornerCurve = .continuous
            incoming.layer.cornerRadius = self.cardRadius
            // The gap is specified in screen widths, before converting to
            // the scaled container's coordinate space.
            let travel = self.cards.bounds.width * (1.0 + Self.gapFraction / Self.slideScale)
            incoming.frame = self.cards.bounds.offsetBy(dx: travel, dy: 0.0)

            // Pan one viewport so the two edges never drift apart.
            UIView.animate(withDuration: 0.29, delay: 0.0, options: [.curveEaseInOut], animations: {
                self.cards.bounds.origin.x = travel
            })
            UIView.animate(withDuration: 0.235, delay: 0.235, options: [.curveEaseInOut], animations: {
                self.cards.transform = .identity
                self.outgoing.layer.cornerRadius = 0.0
                incoming.layer.cornerRadius = 0.0
            }, completion: { [weak self] _ in
                guard let self, self.superview != nil else { return }
                self.removeFromSuperview()
                completion()
            })
        }
        // Scheduling the return transform while UIKit is still shrinking
        // can interrupt the first animation, even with a nonzero delay.
        if self.isShrinking {
            self.pendingSlide = slide
        } else {
            DispatchQueue.main.async(execute: slide)
        }
    }
}
