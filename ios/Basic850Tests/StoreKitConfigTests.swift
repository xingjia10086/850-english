import StoreKit
import StoreKitTest
import XCTest

final class StoreKitConfigTests: XCTestCase {
    func testLocalStoreKitProductsLoad() async throws {
        let url = try XCTUnwrap(Bundle(for: StoreKitConfigTests.self).url(forResource: "Products", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.disableDialogs = true
        session.clearTransactions()

        let products = try await Product.products(for: [
            "com.basic850.english.premium.monthly",
            "com.basic850.english.premium.yearly"
        ])

        XCTAssertEqual(Set(products.map(\.id)), [
            "com.basic850.english.premium.monthly",
            "com.basic850.english.premium.yearly"
        ])

        let monthly = try XCTUnwrap(products.first { $0.id.hasSuffix("monthly") })
        XCTAssertEqual(monthly.subscription?.introductoryOffer?.paymentMode, .freeTrial)
    }
}
