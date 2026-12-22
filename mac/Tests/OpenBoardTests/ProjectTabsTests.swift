import OpenBoardCore
import XCTest
@testable import OpenBoard

final class ProjectTabsTests: XCTestCase {
    @MainActor func testListUsesTheVisibleAnchorAndPreservesHiddenSidebar() throws {
        let store = try ProjectStore.open(path: ":memory:")
        let suite = "OpenBoard-tabs-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(store: store, storePath: ":memory:", defaults: defaults)
        XCTAssertFalse(model.showsProjectTabs)
        let first = try store.createProject(name: "First")
        model.reload()
        model.isSidebarVisible = false
        model.showProjectList()
        XCTAssertTrue(model.isSidebarVisible)
        XCTAssertTrue(model.projectListPresented(at: .sidebar).wrappedValue)

        _ = try store.createProject(name: "Second")
        model.reload()
        model.isSidebarVisible = false
        model.showProjectList()
        model.projectListPresented(at: .sidebar).wrappedValue = false
        XCTAssertTrue(model.showsProjectTabs)
        XCTAssertFalse(model.isSidebarVisible)
        XCTAssertTrue(model.projectListPresented(at: .tabs).wrappedValue)
        model.isSearching = true
        XCTAssertNil(model.projectListAnchor)

        model.archiveProject(first)
        XCTAssertFalse(model.showsProjectTabs)
    }
}
