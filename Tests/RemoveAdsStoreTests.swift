import StoreKitTest
import XCTest
@testable import Aftermark

/// Buys, refunds and restores with Xcode's local App Store. No money and no account are involved.
@MainActor
final class RemoveAdsStoreTests: XCTestCase {
    private let productID = "com.example.aftermark.removeads"
    private var session: SKTestSession!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Aftermark")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defaults = try XCTUnwrap(UserDefaults(suiteName: "RemoveAdsStoreTests"))
        defaults.removePersistentDomain(forName: "RemoveAdsStoreTests")
    }

    func testProductIDMatchesInfoPlist() {
        XCTAssertEqual(MonetizationConfig.current.removeAdsProductID, productID)
    }

    func testPurchaseIsRememberedAndRefundTakesItBack() async throws {
        let store = makeStore()
        store.start()
        try await waitUntil("the price loads") { store.price != nil }
        XCTAssertFalse(store.isOwned)

        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let outcome = await store.purchase(in: scene)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertTrue(store.isOwned)
        XCTAssertNil(store.price, "A bought product is no longer offered")
        XCTAssertTrue(makeStore().isOwned, "The next launch knows about the purchase before the App Store answers")

        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        try await waitUntil("the refund arrives") { !store.isOwned }
        XCTAssertFalse(makeStore().isOwned)
    }

    func testReinstalledAppFindsThePurchase() async throws {
        _ = try await session.buyProduct(identifier: productID)
        let store = makeStore()
        XCTAssertFalse(store.isOwned)
        await store.refreshOwnership()
        XCTAssertTrue(store.isOwned)
    }

    private func makeStore() -> RemoveAdsStore {
        RemoveAdsStore(productID: productID, saved: SavedValues(defaults: defaults))
    }

    private func waitUntil(_ what: String, _ condition: () -> Bool) async throws {
        for _ in 0..<100 {
            if condition() { return }
            try await Task.sleep(for: .milliseconds(200))
        }
        XCTFail("Timed out before \(what)")
    }
}
