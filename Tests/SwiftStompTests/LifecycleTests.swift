import XCTest
@testable import SwiftStomp

/// Lifecycle tests that need no server: the client points at a closed local port.
final class LifecycleTests: XCTestCase {
    private let closedLocalPort = URL(string: "ws://127.0.0.1:1/websocket")!

    private func waitUntilReleased(_ ref: () -> AnyObject?, timeout: TimeInterval = 3) {
        let deadline = Date().addingTimeInterval(timeout)
        while ref() != nil && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    /// Before the fix, URLSession retained SwiftStomp as its delegate, so no instance was ever freed.
    func testInstanceIsReleasedAfterDisconnect() {
        weak var weakClient: SwiftStomp?
        autoreleasepool {
            let client = SwiftStomp(host: closedLocalPort)
            weakClient = client
            client.connect()
            client.disconnect(force: true)
        }
        waitUntilReleased { weakClient }
        XCTAssertNil(weakClient, "SwiftStomp is still retained after disconnect")
    }

    /// Before the fix, deinit called disconnect(force:), which formed a weak reference to the
    /// deallocating object and crashed with "Cannot form weak reference to instance".
    func testReleasingWhileConnectingDoesNotCrash() {
        weak var weakClient: SwiftStomp?
        autoreleasepool {
            let client = SwiftStomp(host: closedLocalPort)
            weakClient = client
            client.connect()
        }
        waitUntilReleased { weakClient }
        XCTAssertNil(weakClient)
    }

    /// A client that was never connected must also be freed.
    func testUnusedInstanceIsReleased() {
        weak var weakClient: SwiftStomp?
        autoreleasepool {
            weakClient = SwiftStomp(host: closedLocalPort)
        }
        waitUntilReleased { weakClient }
        XCTAssertNil(weakClient)
    }
}
