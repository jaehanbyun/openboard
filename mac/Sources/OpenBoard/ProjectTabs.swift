import OpenBoardCore
import SwiftUI

/// Keep the list button reachable even when the project names overflow the window.
struct ProjectTabs: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 4) {
                        ForEach(Array(model.projects.enumerated()), id: \.element.id) { index, project in
                            ProjectTabButton(model: model, project: project, index: index)
                                .id(project.id)
                        }
                    }
                }
                .scrollIndicators(.never)
                .onChange(of: model.selectedProject?.id, initial: true) {
                    if let id = model.selectedProject?.id { proxy.scrollTo(id) }
                }
                .onScrollGeometryChange(for: CGFloat.self, of: { $0.containerSize.width }) { _, _ in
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
