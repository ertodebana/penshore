import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct HomeView: View {
    @StateObject private var library = Library()
    @State private var picking = false
    @State private var reader: OpenReader?
    @State private var problem: Problem?

    var body: some View {
        ZStack {
            if library.files.isEmpty { firstOpen } else { list }
        }
        .onAppear { library.reload() }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf]) { result in
            switch result {
            case .success(let url): add { try library.add(url) }
            case .failure: problem = .cannotOpen
            }
        }
        .fullScreenCover(item: $reader) { item in
            ReaderView(model: item.model) {
                reader = nil
                library.reload()
            }
        }
        .alert(item: $problem) { problem in
            Alert(title: Text(problem.message))
        }
    }

    // MARK: İlk açılış

    private var firstOpen: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            Horizon()
                .frame(height: 170)
                .ignoresSafeArea(edges: .bottom)
            VStack(spacing: 0) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 400)
                    .accessibilityLabel(Text(verbatim: "Penshore"))
                Text("Your library is empty. Add your first PDF.")
                    .font(.title2.weight(.semibold))
                    .padding(.top, 44)
                Text("What you write stays inside the PDF.")
                    .foregroundStyle(Color(uiColor: Theme.secondary))
                    .padding(.top, 8)
                Button { picking = true } label: {
                    Label("Add PDF", systemImage: "plus")
                        .fontWeight(.semibold)
                        .frame(width: 180, height: 52)
                        .foregroundStyle(.white)
                        .background(Color(uiColor: Theme.ink), in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(.top, 28)
                Button("Try the sample page") { add { try library.addSample() } }
                    .frame(height: 44)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 130)
        }
    }

    // MARK: Dosya listesi

    private var list: some View {
        NavigationStack {
            List {
                ForEach(library.files) { file in
                    Button { show(file) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "doc.text")
                                .font(.title3)
                                .foregroundStyle(Color(uiColor: Theme.ink))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: file.title).foregroundStyle(Color(uiColor: Theme.text))
                                Text(file.modified, format: .dateTime.day().month().hour().minute())
                                    .font(.subheadline)
                                    .foregroundStyle(Color(uiColor: Theme.secondary))
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .swipeActions {
                        Button("Delete", role: .destructive) { library.delete(file) }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Library")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Sample page") { add { try library.addSample() } }
                    Button { picking = true } label: { Label("Add PDF", systemImage: "plus") }
                }
            }
        }
    }

    private func add(_ action: () throws -> LibraryFile) {
        do { show(try action()) } catch { problem = .cannotOpen }
    }

    private func show(_ file: LibraryFile) {
        do {
            reader = OpenReader(model: try ReaderModel(url: file.url))
        } catch InkError.locked {
            problem = .locked
        } catch {
            problem = .cannotOpen
        }
    }
}

private struct OpenReader: Identifiable {
    let id = UUID()
    let model: ReaderModel
}

private enum Problem: Int, Identifiable {
    case locked, cannotOpen
    var id: Int { rawValue }

    var message: LocalizedStringKey {
        switch self {
        case .locked: return "This PDF is locked. This trial version can't open locked files yet."
        case .cannotOpen: return "This PDF couldn't be opened."
        }
    }
}

/// Mürekkep dalgası ve arkasında batan güneş.
private struct Horizon: View {
    var body: some View {
        GeometryReader { box in
            Circle()
                .fill(Color(uiColor: Theme.sun))
                .frame(width: 148, height: 148)
                .position(x: box.size.width * 0.77, y: 52)
            Wave().fill(Color(uiColor: Theme.ink))
        }
        .accessibilityHidden(true)
    }
}

private struct Wave: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let middle = rect.minY + 62
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY + 60))
        path.addLine(to: CGPoint(x: rect.minX, y: middle))
        for step in 0...Int(max(1, rect.width / 4)) {
            let x = min(CGFloat(step) * 4, rect.width)
            let angle = x / max(rect.width, 1) * .pi * 4
            path.addLine(to: CGPoint(x: rect.minX + x, y: middle - 34 * sin(angle)))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY + 60))
        path.closeSubpath()
        return path
    }
}
