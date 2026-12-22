import OpenBoardCore
import SwiftUI

/// Keep the list button reachable even when the project names overflow the window.
struct ProjectTabs: View {
    let model: AppModel
    @GestureState private var drag: ProjectTabDrag?
    @ViewState private var frames: [String: CGRect] = [:]
    @ViewState private var width: CGFloat = 0

    nonisolated private static let space = "ProjectTabs"

    var body: some View {
        HStack(spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        let target = drag?.target(in: frames, width: width)
                        ForEach(Array(model.projects.enumerated()), id: \.element.id) { index, project in
                            tab(project, index: index, target: target)
                        }
                    }
                }
                .coordinateSpace(name: Self.space)
                .scrollIndicators(.never)
                .task(id: scrollTarget) {
                    guard let id = scrollTarget else { return }
                    do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                    withAnimation(.snappy(duration: 0.18)) { proxy.scrollTo(id) }
                }
                .onChange(of: model.selectedProject?.id, initial: true) {
                    if let id = model.selectedProject?.id { proxy.scrollTo(id) }
                }
                .onScrollGeometryChange(for: CGFloat.self, of: { $0.containerSize.width }) { _, newWidth in
                    width = newWidth
                    if let id = model.selectedProject?.id { proxy.scrollTo(id, anchor: .center) }
                }
            }
            Divider().frame(height: 18)
            Button {
                model.showProjectList()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "list.bullet")
                    Image(systemName: "chevron.down").font(.caption2.weight(.bold))
                }
            }
            .glassButton()
            .controlSize(.small)
            .focusEffectDisabled()
            .accessibilityLabel("All Projects")
            .help("All Projects (⌘P)")
            .appKitPopover(isPresented: model.projectListPresented(at: .tabs), arrowEdge: .bottom) {
                ProjectList(model: model)
            }
        }
        .frame(height: 40)
        .padding(.horizontal, 12)
    }

    /// Pausing at an edge reveals one more tab at a time.
    private var scrollTarget: String? {
        guard let drag, drag.target(in: frames, width: width) != nil else { return nil }
        if drag.location.x < 24 {
            return model.projects.last { (frames[$0.id]?.minX ?? 0) < -0.5 }?.id
        }
        if drag.location.x > width - 24 {
            return model.projects.first { (frames[$0.id]?.maxX ?? 0) > width + 0.5 }?.id
        }
        return nil
    }

    private func tab(_ project: Project, index: Int, target: String?) -> some View {
        let id = project.id
        let lifted = drag?.id == id
        return ProjectTabButton(model: model, project: project, index: index)
            .background {
                if lifted {
                    RoundedRectangle(cornerRadius: 8).fill(.background)
                        .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
                }
            }
            .padding(.horizontal, 2)
            .offset(x: drag?.offset(for: id, target: target, frames: frames) ?? 0)
            .animation(lifted || target == nil ? nil : .snappy(duration: 0.15), value: target)
            .zIndex(lifted ? 1 : 0)
            .highPriorityGesture(reorder(id))
            // Measure the original slots, not the moving labels.
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { frame in
                frames[id] = frame
            }
            .onDisappear { frames[id] = nil }
            .id(id)
    }

    private func reorder(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .named(Self.space))
            .updating($drag) { value, state, _ in
                guard let frame = frames[id] else { return }
                state = ProjectTabDrag(id: id, location: value.location,
                                       grab: state?.grab ?? value.startLocation.x - frame.minX)
            }
            .onEnded { value in
                guard let target = ProjectTabDrag.target(at: value.location, in: frames, width: width), target != id,
                      model.projects.contains(where: { $0.id == id }),
                      let index = model.projects.firstIndex(where: { $0.id == target }) else { return }
                model.moveProject(id, to: index)
            }
    }
}

struct ProjectTabDrag {
    let id: String
    let location: CGPoint
    let grab: CGFloat

    func target(in frames: [String: CGRect], width: CGFloat) -> String? {
        guard frames[id] != nil else { return nil }
        return Self.target(at: location, in: frames, width: width)
    }

    static func target(at location: CGPoint, in frames: [String: CGRect], width: CGFloat) -> String? {
        guard (0...width).contains(location.x), (0...40).contains(location.y) else { return nil }
        if let hit = frames.first(where: { $0.value.minX <= location.x && location.x < $0.value.maxX }) {
            return hit.key
        }
        guard let last = frames.max(by: { $0.value.maxX < $1.value.maxX }),
              location.x >= last.value.maxX else { return nil }
        return last.key
    }

    func offset(for other: String, target: String?, frames: [String: CGRect]) -> CGFloat {
        guard let source = frames[id], let tab = frames[other] else { return 0 }
        if other == id { return location.x - grab - source.minX }
        guard let target, let end = frames[target] else { return 0 }
        if source.minX < tab.minX && tab.minX <= end.minX { return -source.width }
        if source.minX > tab.minX && tab.minX >= end.minX { return source.width }
        return 0
    }
}

private struct ProjectTabButton: View {
    let model: AppModel
    let project: Project
    let index: Int
    @ViewState private var isHovered = false

    var body: some View {
        let selected = model.destination == .project(project.id) && model.projectDraft == nil
        Button {
            model.pager.show(project.id, model: model)
        } label: {
            HStack(spacing: 6) {
                ProjectTile(icon: project.icon, size: 18)
                Text(project.name)
                    .font(.system(size: 13, weight: selected ? .semibold : .medium))
                    .lineLimit(1)
                    .frame(maxWidth: 164, alignment: .leading)
            }
            .foregroundStyle(selected || isHovered ? Color.primary : Color.secondary)
            .padding(.horizontal, 11)
            .frame(height: 28)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? Color.accentColor.opacity(0.17) : Color.primary.opacity(isHovered ? 0.07 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(index < 9 ? "\(project.name) (⌃\(index + 1))" : project.name)
        .contextMenu { ProjectMenu(model: model, project: project) }
    }
}
