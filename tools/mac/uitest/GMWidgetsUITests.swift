// Drives the simulator's home screen like a player: adds the pet widget, presses its button, opens the Dynamic Island, looks at the
// lock screen. Pictures go to the folder in the OUT environment variable. Started by tools/mac/wg_ios_ui.sh.

import XCTest

final class GMWidgetsUITests: XCTestCase {
    let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let game = XCUIApplication(bundleIdentifier: "com.kaguva.gmwidgets")
    var out: String { ProcessInfo.processInfo.environment["OUT"] ?? "/tmp" }

    override func setUp() { continueAfterFailure = true }

    func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: out + "/ui_" + name + ".png"))
        print("shot \(name)")
    }
    func note(_ s: String) { print("GMWG-UI " + s) }
    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { board.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    @discardableResult func tap(_ e: XCUIElement, _ what: String, _ wait: TimeInterval = 60) -> Bool {
        let ok = e.waitForExistence(timeout: wait)
        note("\(what): \(ok ? "found" : "MISSING")")
        if ok { e.tap() }
        return ok
    }

    /// Opens the widget gallery at this game, goes to a page and adds what is there. Returns after the home screen is back.
    func add(page: Int, _ name: String) {
        XCUIDevice.shared.press(.home); sleep(3); XCUIDevice.shared.press(.home); sleep(2)
        point(0.5, 0.75).press(forDuration: 2.5)
        tap(board.buttons["Edit"], "edit button"); tap(board.buttons["Add Widget"], "add widget menu"); sleep(3)
        let search = board.searchFields.firstMatch
        if tap(search, "search field") { search.typeText("GMWidgets") }
        sleep(3)
        let cell = board.cells.containing(NSPredicate(format: "label CONTAINS[c] 'GMWidgets'")).firstMatch
        if cell.exists { cell.tap() } else { tap(board.staticTexts["GMWidgets"].firstMatch, "result") }
        sleep(6)
        // a tap at the right end of the gallery's page dots goes one page on
        for _ in 0..<page { point(0.64, 0.856).tap(); sleep(3) }
        sleep(15); shot("gallery_" + name)
        tap(board.buttons.containing(NSPredicate(format: "label CONTAINS[c] 'Add Widget'")).firstMatch, "add"); sleep(3)
        if board.buttons["Done"].waitForExistence(timeout: 5) { board.buttons["Done"].tap() } else { XCUIDevice.shared.press(.home) }
        sleep(8); shot("home_" + name)
    }

    func testA_addWidget() { XCUIDevice.shared.press(.home); add(page: 0, "small") }

    /// The medium size on top: its Feed button works without opening the game (iOS 17)
    func testB_feedButton() {
        add(page: 1, "medium")
        game.terminate(); sleep(3)
        let feed = board.descendants(matching: .any).matching(NSPredicate(format: "label == 'Feed'")).firstMatch
        if feed.waitForExistence(timeout: 5) { note("feed at \(feed.frame)"); feed.tap() }
        else { note("feed by place"); print(board.debugDescription.prefix(12000)) }
        sleep(8); shot("after_feed")
        note("game state \(game.state.rawValue) (1 = not running: the button stayed on the home screen)")
    }

    func testF_customView() { add(page: 5, "custom") }

    func testC_island() {
        XCUIDevice.shared.press(.home); sleep(3); shot("island_compact")
        point(0.5, 0.035).press(forDuration: 1.8)
        sleep(1); shot("island_expanded")
        XCUIDevice.shared.press(.home); sleep(2)
    }

    func testD_lockScreen() {
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton")); sleep(3)
        XCUIDevice.shared.press(.home); sleep(4); shot("lock")
        XCUIDevice.shared.press(.home); sleep(2)
        point(0.5, 0.95).press(forDuration: 0.05, thenDragTo: point(0.5, 0.3)); sleep(3); shot("unlocked")
    }

    func testE_openByTap() {
        XCUIDevice.shared.press(.home); sleep(3)
        point(0.25, 0.2).tap()
        sleep(8); shot("opened"); note("game state \(game.state.rawValue)")
    }
}
