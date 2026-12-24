import SwiftUI

@MainActor
struct ReaderView: View {
    @StateObject private var model: ReaderModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var shareURL: SharedFile?
    @State private var closing = false
    private let onClose: () -> Void

    init(model: ReaderModel, onClose: @escaping () -> Void) {
        _model = StateObject(wrappedValue: model)
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider()
            ZStack(alignment: .bottom) {
                PageCanvas(model: model)
                    .ignoresSafeArea(edges: .bottom)
                PenBar(model: model)
                    .padding(.bottom, 12)
                    .opacity(model.isWriting ? 0.12 : 1)
                    .allowsHitTesting(!model.isWriting)
                    .animation(.easeOut(duration: 0.18), value: model.isWriting)
            }
        }
        .background(Color.white)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { model.save() }
        }
        .sheet(item: $shareURL) { file in
            ShareSheet(url: file.url)
        }
        .alert("Couldn't save inside the PDF", isPresented: $model.saveFailed) {
            // Yazı çalışma dosyasında durduğu için kullanıcı ekranda hapsolmasın.
            Button("OK", role: .cancel) { if closing { onClose() } }
        } message: {
            Text("Your writing is safe in Penshore. It will try again next time.")
        }
    }

    private var topBar: some View {
        ZStack {
            Text(model.title)
                .font(.headline)
                .lineLimit(1)
                .frame(maxWidth: 300)

            HStack(spacing: 4) {
                Button(action: close) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left").fontWeight(.semibold)
                        Text("Library")
                    }
                    .frame(height: 44)
                }
                .disabled(model.isSaving)
                if model.isSaving { ProgressView().padding(.leading, 8) }

                BarButton("chevron.up", "Previous page", enabled: model.pageIndex > 0) { model.turnPage(by: -1) }
                    .padding(.leading, 12)
                Text(verbatim: "\(model.pageIndex + 1) / \(model.pageCount)")
                    .monospacedDigit()
                    .foregroundStyle(Color(uiColor: Theme.secondary))
                BarButton("chevron.down", "Next page", enabled: model.pageIndex + 1 < model.pageCount) {
                    model.turnPage(by: 1)
                }

                Spacer()

                BarButton("arrow.uturn.backward", "Undo", enabled: model.canUndo) { model.canvas?.undo() }
                BarButton("arrow.uturn.forward", "Redo", enabled: model.canRedo) { model.canvas?.redo() }
                BarButton("hand.draw", "Draw with finger", on: model.fingerDraws) { model.toggleFinger() }
                BarButton(model.zoomLocked ? "lock.fill" : "lock.open", "Lock zoom", on: model.zoomLocked) {
                    model.zoomLocked.toggle()
                }
                Text(verbatim: "\(model.zoomPercent)%")
                    .monospacedDigit()
                    .frame(width: 54, alignment: .leading)
                BarButton("square.and.arrow.up", "Share", enabled: !model.isSaving, action: share)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
    }

    private func close() {
        closing = true
        model.save { saved in
            if saved { onClose() }
        }
    }

    private func share() {
        model.save { saved in
            if saved { shareURL = SharedFile(url: model.session.url) }
        }
    }
}

private struct BarButton: View {
    let symbol: String
    let label: LocalizedStringKey
    let enabled: Bool
    let on: Bool
    let action: () -> Void

    init(
        _ symbol: String, _ label: LocalizedStringKey,
        enabled: Bool = true, on: Bool = false, action: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.label = label
        self.enabled = enabled
        self.on = on
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(Color(uiColor: on ? Theme.ink : Theme.text))
                .frame(width: 44, height: 40)
                .background(on ? Color(uiColor: Theme.soft) : .clear, in: RoundedRectangle(cornerRadius: 10))
                .opacity(enabled ? 1 : 0.3)
        }
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Alttaki kalem çubuğu. Yazarken solar, kalem kalkınca geri gelir.
@MainActor
private struct PenBar: View {
    @ObservedObject var model: ReaderModel

    var body: some View {
        HStack(spacing: 4) {
            kinds
            separator
            colors
            separator
            widths
        }
        .padding(.horizontal, 10)
        .frame(height: 58)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color(uiColor: Theme.line)) }
        .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
    }

    private var kinds: some View {
        ForEach(PenKind.allCases) { kind in
            Button { model.kind = kind } label: {
                Image(systemName: kind.symbol)
                    .font(.system(size: 21))
                    .foregroundStyle(Color(uiColor: model.kind == kind ? Theme.ink : Theme.text))
                    .frame(width: 46, height: 44)
                    .background(selection(model.kind == kind))
            }
            .accessibilityLabel(Text(verbatim: kind.label))
            .accessibilityAddTraits(model.kind == kind ? .isSelected : [])
        }
    }

    private var colors: some View {
        ForEach(Theme.penColors.indices, id: \.self) { index in
            Button { model.colorIndex = index } label: {
                Circle()
                    .fill(Color(uiColor: Theme.penColors[index]))
                    .frame(width: 22, height: 22)
                    .padding(5)
                    .overlay {
                        if model.colorIndex == index {
                            Circle().strokeBorder(Color(uiColor: Theme.ink), lineWidth: 2)
                        }
                    }
                    .frame(width: 40, height: 44)
            }
            .accessibilityLabel(colorName(index))
            .accessibilityAddTraits(model.colorIndex == index ? .isSelected : [])
        }
        // Fosforlu hep sarı, silginin rengi yok.
        .disabled(model.kind == .highlighter || model.kind == .eraser)
        .opacity(model.kind == .highlighter || model.kind == .eraser ? 0.3 : 1)
    }

    private var widths: some View {
        ForEach(0..<3, id: \.self) { index in
            Button { model.widthIndex = index } label: {
                Capsule()
                    .fill(Color(uiColor: model.widthIndex == index ? Theme.ink : Theme.text))
                    .frame(width: 20, height: [1.5, 3, 5.5][index])
                    .frame(width: 42, height: 44)
                    .background(selection(model.widthIndex == index))
            }
            .accessibilityLabel(widthName(index))
            .accessibilityAddTraits(model.widthIndex == index ? .isSelected : [])
        }
        .disabled(model.kind == .eraser)
        .opacity(model.kind == .eraser ? 0.3 : 1)
    }

    private var separator: some View {
        Rectangle()
            .fill(Color(uiColor: Theme.line))
            .frame(width: 1, height: 26)
            .padding(.horizontal, 5)
    }

    private func selection(_ selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(selected ? Color(uiColor: Theme.soft) : Color.clear)
    }

    private func colorName(_ index: Int) -> LocalizedStringKey {
        let names: [LocalizedStringKey] = ["Black", "Blue", "Red", "Green"]
        return names[index]
    }

    private func widthName(_ index: Int) -> LocalizedStringKey {
        let names: [LocalizedStringKey] = ["Thin", "Medium", "Thick"]
        return names[index]
    }
}

private struct SharedFile: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
