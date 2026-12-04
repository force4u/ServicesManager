import SwiftUI
import Combine
import UniformTypeIdentifiers
import AppKit

enum WorkflowStatus: String {
    case active = "稼働中"
    case stopped = "停止中"
}

struct WorkflowItem: Identifiable, Hashable {
    let id: String
    let url: URL
    let name: String
    let version: String
    let status: WorkflowStatus
    let icon: NSImage
}

@MainActor
final class ServicesManagerViewModel: ObservableObject {
    @Published var items: [WorkflowItem] = []
    @Published var selection: Set<WorkflowItem.ID> = []

    private let fileManager = FileManager.default

    private var activeDirURL: URL {
        fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Services", isDirectory: true)
    }

    private var removedDirURL: URL {
        fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Services (Removed)", isDirectory: true)
    }

    private var fallbackIcon: NSImage {
        let automatorIconPath = "/System/Library/Frameworks/Automator.framework/Versions/A/Resources/AutomatorService.icns"
        if fileManager.fileExists(atPath: automatorIconPath),
           let img = NSImage(contentsOfFile: automatorIconPath) {
            return img
        }
        if let utType = UTType("com.apple.automator-workflow") {
            return NSWorkspace.shared.icon(for: utType)
        }
        return NSWorkspace.shared.icon(for: .folder)
    }

    init() {
        ensureDirectoriesExist()
        reload()
    }

    func ensureDirectoriesExist() {
        for dir in [activeDirURL, removedDirURL] {
            if !fileManager.fileExists(atPath: dir.path) {
                try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
            }
        }
    }
    
    func editSelected() {
        let automatorURL = URL(fileURLWithPath: "/System/Applications/Automator.app")

        // カスタムアイコンを外せたものだけを開く
        let urls = selectedItems.map(\.url).filter {
            NSWorkspace.shared.setIcon(nil, forFile: $0.path, options: [])
        }
        guard !urls.isEmpty else { return }

        NSWorkspace.shared.open(urls,
                                withApplicationAt: automatorURL,
                                configuration: NSWorkspace.OpenConfiguration())
        reload()
    }

    func reload() {
        ensureDirectoriesExist()

        let previousSelectionIDs = selection
        var collected: [WorkflowItem] = []

        collected.append(contentsOf: scanDirectory(activeDirURL, status: .active))
        collected.append(contentsOf: scanDirectory(removedDirURL, status: .stopped))

        collected.sort { lhs, rhs in
            lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }

        items = collected
        let validIDs = Set(collected.map(\.id))
        selection = previousSelectionIDs.intersection(validIDs)
    }

    func stopSelected() {
        let targets = selectedItems.filter { $0.status == .active }
        guard !targets.isEmpty else { return }

        ensureDirectoriesExist()
        for item in targets {
            let destination = uniqueSpaceNumberedURL(for: item.url.lastPathComponent, in: removedDirURL)
            try? fileManager.moveItem(at: item.url, to: destination)
        }
        reload()
    }

    func loadSelected() {
        let targets = selectedItems.filter { $0.status == .stopped }
        guard !targets.isEmpty else { return }

        ensureDirectoriesExist()
        for item in targets {
            let destination = uniqueSpaceNumberedURL(for: item.url.lastPathComponent, in: activeDirURL)
            try? fileManager.moveItem(at: item.url, to: destination)
        }
        reload()
    }

    func trashSelected() {
        let targets = selectedItems
        guard !targets.isEmpty else { return }

        for item in targets {
            try? fileManager.trashItem(at: item.url, resultingItemURL: nil)
        }
        selection.subtract(targets.map(\.id))
        reload()
    }

    func updateSelected() {
        let targets = selectedItems
        guard !targets.isEmpty else { return }

        for item in targets {
            updateWorkflowPresentation(for: item.url)
        }
        reload()
    }

    func openServicesFolder() {
        ensureDirectoriesExist()
        NSWorkspace.shared.open(activeDirURL)
    }

    private var selectedItems: [WorkflowItem] {
        items.filter { selection.contains($0.id) }
    }

    private func updateWorkflowPresentation(for workflowURL: URL) {
        let quickLookDirURL = workflowURL.appendingPathComponent("Contents/QuickLook", isDirectory: true)
        let thumbnailURL = quickLookDirURL.appendingPathComponent("Thumbnail.png")
        let previewURL = quickLookDirURL.appendingPathComponent("Preview.png")

        // 1. Thumbnail があれば Preview にコピー(return しない)
        if fileManager.fileExists(atPath: thumbnailURL.path) {
            do {
                if fileManager.fileExists(atPath: previewURL.path) {
                    try fileManager.removeItem(at: previewURL)
                }
                try fileManager.copyItem(at: thumbnailURL, to: previewURL)
            } catch {
                print("Preview コピー失敗: \(error)")
            }
        }

        // 2. アイコン元画像: Thumbnail を優先し、無ければ workflowCustomImage
        guard let image = NSImage(contentsOf: thumbnailURL)
                ?? loadWorkflowCustomImage(for: workflowURL) else {
            print("アイコン元画像なし: \(workflowURL.lastPathComponent)")
            return
        }

        // 3. フォルダアイコンを設定し、結果を確認
        let ok = NSWorkspace.shared.setIcon(image, forFile: workflowURL.path, options: [])
        print("setIcon \(ok ? "成功" : "失敗"): \(workflowURL.path)")
    }

    private func loadWorkflowCustomImage(for workflowURL: URL) -> NSImage? {
        let resourcesDirURL = workflowURL.appendingPathComponent("Contents/Resources", isDirectory: true)
        let imageExtensions: Set<String> = [
            "icns", "png", "tiff", "tif", "jpg", "jpeg", "gif", "bmp", "webp", "heic"
        ]

        guard let contents = try? fileManager.contentsOfDirectory(
            at: resourcesDirURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        let matchedURL = contents.first { url in
            let stem = url.deletingPathExtension().lastPathComponent
            let ext = url.pathExtension.lowercased()
            return stem == "workflowCustomImage" && imageExtensions.contains(ext)
        }

        guard let targetURL = matchedURL else {
            return nil
        }

        return NSImage(contentsOf: targetURL)
    }

    private func scanDirectory(_ directoryURL: URL, status: WorkflowStatus) -> [WorkflowItem] {
        guard let urls = try? fileManager.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return urls
            .filter { $0.pathExtension.lowercased() == "workflow" }
            .map { url in
                WorkflowItem(
                    id: url.path,
                    url: url,
                    name: url.lastPathComponent,
                    version: readBundleVersion(from: url),
                    status: status,
                    icon: loadWorkflowIcon(for: url)
                )
            }
    }

    private func readBundleVersion(from workflowURL: URL) -> String {
        let infoPlistURL = workflowURL.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: infoPlistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let version = plist["CFBundleVersion"] as? String else {
            return "-"
        }
        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "-" : trimmed
    }

    private func loadWorkflowIcon(for workflowURL: URL) -> NSImage {
        let customIconURL = workflowURL.appendingPathComponent("Contents/QuickLook/Thumbnail.png")
        if fileManager.fileExists(atPath: customIconURL.path),
           let customImage = NSImage(contentsOf: customIconURL) {
            return customImage
        }
        return fallbackIcon
    }

    private func uniqueSpaceNumberedURL(for fileName: String, in destinationDir: URL) -> URL {
        let baseURL = destinationDir.appendingPathComponent(fileName)
        if !fileManager.fileExists(atPath: baseURL.path) {
            return baseURL
        }

        let nsName = fileName as NSString
        let stem = nsName.deletingPathExtension
        let ext = nsName.pathExtension

        var index = 2
        while true {
            let candidateName: String
            if ext.isEmpty {
                candidateName = "\(stem) \(index)"
            } else {
                candidateName = "\(stem) \(index).\(ext)"
            }
            let candidateURL = destinationDir.appendingPathComponent(candidateName)
            if !fileManager.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
            index += 1
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel = ServicesManagerViewModel()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button("停止") {
                    viewModel.stopSelected()
                }
                .disabled(viewModel.selection.isEmpty)

                Button("ロード") {
                    viewModel.loadSelected()
                }
                .disabled(viewModel.selection.isEmpty)

                Button("削除") {
                    viewModel.trashSelected()
                }
                .disabled(viewModel.selection.isEmpty)

                Button("更新") {
                    viewModel.updateSelected()
                }
                Button("編集") {
                    viewModel.editSelected()
                }
                .disabled(viewModel.selection.isEmpty)

                Spacer()

                Button("フォルダを開く") {
                    viewModel.openServicesFolder()
                }
            }
            .padding(12)

            Divider()

            List(selection: $viewModel.selection) {
                ForEach(viewModel.items) { item in
                    HStack(spacing: 12) {
                        Image(nsImage: item.icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 24, height: 24)

                        Text(item.name)
                            .lineLimit(1)

                        Spacer()

                        Text(item.version)
                            .foregroundStyle(.secondary)
                            .frame(width: 110, alignment: .trailing)

                        Text(item.status.rawValue)
                            .foregroundStyle(item.status == .active ? .primary : .secondary)
                            .frame(width: 64, alignment: .trailing)
                    }
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                    .tag(item.id)
                }
            }
        }
        .frame(minWidth: 560, minHeight: 360)
        .onDisappear {
            NSApplication.shared.terminate(nil)
        }
    }
}

#Preview {
    ContentView()
}
