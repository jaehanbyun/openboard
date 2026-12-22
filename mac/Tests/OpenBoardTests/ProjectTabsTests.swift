import OpenBoardCore
import XCTest
@testable import OpenBoard

final class ProjectTabsTests: XCTestCase {
    @MainActor func testDroppingTabsReordersProjectsWithoutChangingTheOpenBoard() throws {
        let store = try ProjectStore.open(path: ":memory:")
        let first = try store.createProject(name: "First")
        let second = try store.createProject(name: "Second")
        let third = try store.createProject(name: "Third")
        let suite = "OpenBoard-tabs-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(store: store, storePath: ":memory:", defaults: defaults)
        model.landPager(on: second.id)
        model.isSidebarVisible = false

        model.moveProject(first.id, to: 2)
        XCTAssertEqual(model.projects.map(\.id), [second.id, third.id, first.id])
        XCTAssertEqual(model.selectedProject?.id, second.id)
        XCTAssertEqual(model.pager.adjacentID(1, model: model), third.id)
        model.moveProject(first.id, to: 0)
        XCTAssertEqual(model.projects.map(\.id), [first.id, second.id, third.id])
        model.moveProject(second.id, to: 0)
        model.reload()
        XCTAssertEqual(model.projects.map(\.id), [second.id, first.id, third.id])
        XCTAssertEqual(model.selectedProject?.id, second.id)
        XCTAssertFalse(model.isSidebarVisible)
        XCTAssertNil(model.errorMessage)
    }

    @MainActor func testTabDragPreviewsVariableWidthSlotsAndCancelsOutsideTheStrip() {
        let frames = [
            "a": CGRect(x: -20, y: 6, width: 100, height: 28),
            "b": CGRect(x: 80, y: 6, width: 150, height: 28),
            "c": CGRect(x: 230, y: 6, width: 80, height: 28),
        ]
        let right = ProjectTabDrag(id: "a", location: CGPoint(x: 270, y: 14), grab: 70)
        XCTAssertEqual(right.target(in: frames, width: 350), "c")
        XCTAssertEqual(right.offset(for: "a", target: "c", frames: frames), 220)
        XCTAssertEqual(right.offset(for: "b", target: "c", frames: frames), -100)
        XCTAssertEqual(right.offset(for: "c", target: "c", frames: frames), -100)
        let left = ProjectTabDrag(id: "c", location: CGPoint(x: 190, y: 14), grab: 10)
        XCTAssertEqual(left.target(in: frames, width: 350), "b")
        XCTAssertEqual(left.offset(for: "a", target: "b", frames: frames), 0)
        XCTAssertEqual(left.offset(for: "b", target: "b", frames: frames), 80)
        let end = ProjectTabDrag(id: "b", location: CGPoint(x: 338, y: 28), grab: 10)
        XCTAssertEqual(end.target(in: frames, width: 350), "c")
        XCTAssertNil(end.target(in: frames, width: 320))
        let outside = ProjectTabDrag(id: "a", location: CGPoint(x: 190, y: 64), grab: 10)
        XCTAssertNil(outside.target(in: frames, width: 350))
        XCTAssertNil(right.target(in: [:], width: 350))
    }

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
