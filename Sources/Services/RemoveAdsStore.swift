import OSLog
import StoreKit
import UIKit

/// Sells the one-time Remove Ads purchase with StoreKit 2. Without a connection there is simply no offer.
@MainActor
final class RemoveAdsStore {
    enum Outcome {
        case purchased
        case pending
        case cancelled
        case failed
    }

    /// Runs after the price loads and after ownership changes, for example through a refund.
    var onChange: (() -> Void)?

    private(set) var isOwned: Bool

    private let productID: String
    private let saved: SavedValues
    private var product: Product?
    private var updates: Task<Void, Never>?
    private var isLoading = false
    private let log = Logger(subsystem: "Aftermark", category: "store")

    init(productID: String, saved: SavedValues) {
        self.productID = productID
        self.saved = saved
        isOwned = saved.ownsRemoveAds
    }

    deinit {
        updates?.cancel()
    }

    /// Localized by the App Store. Nil until the product loads, and after it was bought.
    var price: String? { isOwned ? nil : product?.displayPrice }

    func start() {
        guard !productID.isEmpty, updates == nil else { return }
        // Delivers purchases that were approved later, made on another device or refunded.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshOwnership()
            }
        }
        Task { await refreshOwnership() }
        loadProduct()
    }

    /// Safe to call often. Tries again after an earlier failure.
    func loadProduct() {
        guard !productID.isEmpty, product == nil, !isLoading else { return }
        isLoading = true
        Task {
            do {
                product = try await Product.products(for: [productID]).first
                if product == nil { log.info("The App Store does not know \(self.productID, privacy: .public)") }
            } catch {
                log.error("The product did not load: \(error.localizedDescription)")
            }
            isLoading = false
            onChange?()
        }
    }

    func purchase(in scene: UIWindowScene) async -> Outcome {
        guard let product else { return .failed }
        do {
            switch try await product.purchase(confirmIn: scene) {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshOwnership()
                return isOwned ? .purchased : .failed
            case .success(.unverified):
                log.error("Ignored a transaction the App Store did not sign")
                return .failed
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch {
            log.error("Purchase failed: \(error.localizedDescription)")
            return .failed
        }
    }

    /// Asks the App Store for earlier purchases. Returns whether Remove Ads is owned afterwards.
    func restore() async throws -> Bool {
        try await AppStore.sync()
        await refreshOwnership()
        return isOwned
    }

    /// Reads the App Store's signed records. They are kept on the device, so this works offline too.
    func refreshOwnership() async {
        var found = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == productID, transaction.revocationDate == nil {
                found = true
            }
        }
        guard found != isOwned else { return }
        isOwned = found
        saved.ownsRemoveAds = found
        onChange?()
    }
}
