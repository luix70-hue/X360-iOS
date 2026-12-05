import SwiftUI
import UniformTypeIdentifiers

private struct LibraryGame: Identifiable, Codable {
    let id = UUID()
    let name: String
    let detail: String
    let symbol: String
    let bookmarkData: Data?

    var fileURL: URL? {
        guard let bookmarkData else { return nil }
        var stale = false
        return try? URL(resolvingBookmarkData: bookmarkData, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
    }
}

private enum LibraryStore {
    private static let key = "x360.library.v1"

    static func load() -> [LibraryGame] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let games = try? JSONDecoder().decode([LibraryGame].self, from: data) else {
            return [LibraryGame(name: "Mi biblioteca", detail: "Importa tus juegos para empezar", symbol: "gamecontroller.fill", bookmarkData: nil)]
        }
        return games
    }

    static func save(_ games: [LibraryGame]) {
        guard let data = try? JSONEncoder().encode(games) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

struct ContentView: View {
    @State private var showBoot = true
    @State private var showImporter = false
    @State private var selectedID: UUID?
    @State private var games: [LibraryGame] = LibraryStore.load()

    private var selectedGame: LibraryGame? {
        games.first(where: { $0.id == selectedID }) ?? games.first
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.025, green: 0.07, blue: 0.045), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            if showBoot {
                bootScreen
                    .transition(.opacity)
            } else {
                dashboard
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: true,
            onCompletion: importFiles
        )
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.easeInOut(duration: 0.45)) { showBoot = false }
            }
        }
    }

    private var bootScreen: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(Color.green.opacity(0.13)).frame(width: 150, height: 150)
                Circle().stroke(Color.green.opacity(0.8), lineWidth: 3).frame(width: 112, height: 112)
                Image(systemName: "x.circle")
                    .font(.system(size: 72, weight: .light))
                    .foregroundStyle(.green)
            }
            Text("X360").font(.system(size: 34, weight: .black, design: .rounded)).tracking(7)
            Text("INICIANDO CONSOLA").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(.green.opacity(0.8))
            ProgressView().tint(.green).frame(width: 120).padding(.top, 12)
        }
    }

    private var dashboard: some View {
        VStack(spacing: 0) {
            header
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    welcome
                    librarySection
                    selectedPanel
                    quickActions
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 36)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "x.circle").font(.system(size: 27, weight: .medium)).foregroundStyle(.green)
            Text("X360").font(.system(size: 20, weight: .black, design: .rounded)).tracking(3)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("JUGADOR").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.green)
                Text("Invitado").font(.system(size: 13, weight: .semibold))
            }
            ZStack {
                Circle().fill(Color.white.opacity(0.1)).frame(width: 38, height: 38)
                Image(systemName: "person.fill").foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background(.black.opacity(0.35))
        .overlay(alignment: .bottom) { Rectangle().fill(.green.opacity(0.35)).frame(height: 1) }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("DASHBOARD").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(.green)
            Text("¿A qué vamos a jugar?").font(.system(size: 27, weight: .bold, design: .rounded))
            Text("Tu espacio para organizar tus juegos de Xbox 360.")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.58))
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("MIS JUEGOS").font(.system(size: 12, weight: .heavy, design: .monospaced)).tracking(2)
                Spacer()
                Text("\(games.count) ELEMENTOS").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.green)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(games) { game in
                        Button { selectedID = game.id } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13).fill(
                                        LinearGradient(colors: [Color.green.opacity(0.35), Color.black.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    )
                                    Image(systemName: game.symbol).font(.system(size: 35, weight: .light)).foregroundStyle(.green)
                                }
                                .frame(width: 142, height: 100)
                                Text(game.name).font(.system(size: 12, weight: .bold)).lineLimit(1)
                                Text(game.detail).font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
                            }
                            .padding(9)
                            .frame(width: 160, alignment: .leading)
                            .background(selectedGame?.id == game.id ? Color.green.opacity(0.13) : Color.white.opacity(0.045))
                            .clipShape(RoundedRectangle(cornerRadius: 17))
                            .overlay(RoundedRectangle(cornerRadius: 17).stroke(selectedGame?.id == game.id ? .green : .white.opacity(0.08), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    Button { showImporter = true } label: {
                        VStack(spacing: 12) {
                            Image(systemName: "plus.circle.fill").font(.system(size: 34)).foregroundStyle(.green)
                            Text("IMPORTAR").font(.system(size: 10, weight: .heavy, design: .monospaced)).tracking(1)
                        }
                        .frame(width: 130, height: 160)
                        .background(Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var selectedPanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("SELECCIÓN ACTUAL").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(.green)
            HStack(spacing: 15) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.14))
                    Image(systemName: selectedGame?.symbol ?? "gamecontroller.fill").font(.system(size: 35)).foregroundStyle(.green)
                }.frame(width: 86, height: 86)
                VStack(alignment: .leading, spacing: 6) {
                    Text(selectedGame?.name ?? "Sin juego seleccionado").font(.system(size: 17, weight: .bold))
                    Text(selectedGame?.fileURL?.lastPathComponent ?? "Selecciona o importa un archivo")
                        .font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.5)).lineLimit(2)
                    Text(selectedGame?.fileURL == nil ? "BIBLIOTECA VACÍA" : "ARCHIVO AÑADIDO")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced)).foregroundStyle(.green)
                }
                Spacer(minLength: 0)
            }
            Text("La biblioteca organiza archivos; la emulación de juegos todavía no está implementada.")
                .font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
        }
        .padding(16)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.green.opacity(0.22), lineWidth: 1))
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            actionTile("Importar juego", icon: "square.and.arrow.down") { showImporter = true }
            actionTile("Mi perfil", icon: "person.crop.circle") {}
            actionTile("Ajustes", icon: "gearshape") {}
        }
    }

    private func actionTile(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 19)).foregroundStyle(.green)
                Text(title).font(.system(size: 10, weight: .semibold))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(Color.white.opacity(0.05)).clipShape(RoundedRectangle(cornerRadius: 13))
        }.buttonStyle(.plain)
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else { return }
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.lowercased()
            let supported = ["iso", "xex", "god", "con", "live", "pirs"]
            let format = supported.contains(ext) ? ext.uppercased() : "FORMATO NO VERIFICADO"
            let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            let game = LibraryGame(
                name: url.deletingPathExtension().lastPathComponent,
                detail: format,
                symbol: "gamecontroller.fill",
                bookmarkData: bookmark
            )
            games.append(game)
            selectedID = game.id
        }
        LibraryStore.save(games)
    }
}
