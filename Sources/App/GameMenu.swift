import StoreKit
import UIKit

/// The menu behind the gear: Remove Ads, restore and privacy, in the system's own style.
@MainActor
struct GameMenu {
    let monetization: Monetization
    let presenter: UIViewController

    private var store: RemoveAdsStore { monetization.store }

    func show() {
        let price = store.price
        let menu = UIAlertController(title: nil, message: price == nil ? nil : L10n.removeAdsNote, preferredStyle: .alert)
        if let price {
            menu.addAction(UIAlertAction(title: L10n.removeAds(price: price), style: .default) { _ in buy() })
        }
        if !store.isOwned {
            menu.addAction(UIAlertAction(title: L10n.restore, style: .default) { _ in restore() })
        }
        if monetization.consent.needsPrivacyEntry {
            menu.addAction(UIAlertAction(title: L10n.privacy, style: .default) { _ in
                monetization.consent.showPrivacyOptions(from: presenter)
            })
        }
        if menu.actions.isEmpty { menu.message = L10n.adsRemoved }
        menu.addAction(UIAlertAction(title: L10n.cancel, style: .cancel))
        presenter.present(menu, animated: true)
    }

    func buy() {
        guard let scene = presenter.view.window?.windowScene else { return }
        Task {
            switch await store.purchase(in: scene) {
            case .purchased: tell(L10n.adsRemoved)
            case .pending: tell(L10n.purchasePending)
            case .failed: tell(L10n.purchaseFailed)
            case .cancelled: break
            }
        }
    }

    private func restore() {
        Task {
            do {
                tell(try await store.restore() ? L10n.adsRemoved : L10n.nothingToRestore)
            } catch StoreKitError.userCancelled {
                return
            } catch {
                tell(L10n.purchaseFailed)
            }
        }
    }

    private func tell(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: L10n.ok, style: .default))
        presenter.present(alert, animated: true)
    }
}
