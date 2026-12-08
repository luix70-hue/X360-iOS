import SwiftUI
import UniformTypeIdentifiers

private struct LibraryGame: Identifiable, Codable {
    let id = UUID()
    let name: String
    let detail: String
    let symbol: String
    let bookmarkData: Data?
    var isContentPackage: Bool? = nil
    var parentGameID: UUID? = nil
    var coverURL: String? = nil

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
    @State private var showControls = false
    @State private var showGameSettings = false
    @State private var importDLCForGameID: UUID?
    @State private var selectedID: UUID?
    @State private var games: [LibraryGame] = LibraryStore.load()
    @State private var bootSpin = false
    @State private var bootPulse = false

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
            allowedContentTypes: [.item, .folder],
            allowsMultipleSelection: true,
            onCompletion: importFiles
        )
        .sheet(isPresented: $showControls) { controlsSheet }
        .sheet(isPresented: $showGameSettings) { gameSettingsSheet }
        .onAppear {
            withAnimation(.linear(duration: 5.5).repeatForever(autoreverses: false)) {
                bootSpin = true
            }
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                bootPulse = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                withAnimation(.easeInOut(duration: 0.7)) { showBoot = false }
            }
        }
    }

    private var bootScreen: some View {
        GeometryReader { proxy in
            ZStack {
                RadialGradient(
                    colors: [Color(red: 0.04, green: 0.28, blue: 0.12), .black, .black],
                    center: .center,
                    startRadius: 8,
                    endRadius: proxy.size.width * 0.78
                )
                .ignoresSafeArea()

                Circle()
                    .fill(Color.green.opacity(bootPulse ? 0.19 : 0.07))
                    .frame(width: 250, height: 250)
                    .blur(radius: 34)
                    .scaleEffect(bootPulse ? 1.12 : 0.88)

                ZStack {
                    Circle()
                        .stroke(Color.green.opacity(0.13), lineWidth: 1)
                        .frame(width: 190, height: 190)

                    Circle()
                        .trim(from: 0.04, to: 0.72)
                        .stroke(
                            AngularGradient(
                                colors: [.green.opacity(0.08), .green, Color(red: 0.72, green: 1, blue: 0.45)],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 176, height: 176)
                        .rotationEffect(.degrees(bootSpin ? 360 : 0))

                    Circle()
                        .trim(from: 0.12, to: 0.48)
                        .stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                        .frame(width: 148, height: 148)
                        .rotationEffect(.degrees(bootSpin ? -360 : 0))

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.green.opacity(0.28), Color.green.opacity(0.04), .clear],
                                center: .center,
                                startRadius: 5,
                                endRadius: 68
                            )
                        )
                        .frame(width: 138, height: 138)

                    Image(systemName: "x.circle")
                        .font(.system(size: 83, weight: .ultraLight))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.green)
                        .shadow(color: .green.opacity(bootPulse ? 0.95 : 0.35), radius: bootPulse ? 24 : 9)
                        .scaleEffect(bootPulse ? 1.04 : 0.96)
                }

                VStack(spacing: 0) {
                    Spacer()
                    Text("XBOX 360")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .tracking(8)
                        .foregroundStyle(.white)
                    Text("X360 iOS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(4)
                        .foregroundStyle(.green.opacity(0.9))
                        .padding(.top, 8)
                    HStack(spacing: 8) {
                        ProgressView().tint(.green)
                        Text("INICIANDO CONSOLA")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .tracking(2)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(.top, 25)
                    Spacer().frame(height: 64)
                }
                .padding(.horizontal, 24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var dashboard: some View {
        VStack(spacing: 0) {
            header
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    welcome
                    librarySection
                    contentSection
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
            Text("Organiza archivos importados. La consola aún no verifica ni ejecuta los juegos.")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.58))
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("ARCHIVOS IMPORTADOS").font(.system(size: 12, weight: .heavy, design: .monospaced)).tracking(2)
                Spacer()
                Text("\(games.filter { $0.isContentPackage != true && $0.fileURL != nil }.count) ARCHIVOS").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.green)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(games.filter { $0.isContentPackage != true }) { game in
                        Button { selectedID = game.id } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13).fill(
                                        LinearGradient(colors: [Color.green.opacity(0.35), Color.black.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    )
                                    // Unverified search results must never masquerade as official game art.
                                    Image(systemName: game.symbol)
                                        .font(.system(size: 35, weight: .light))
                                        .foregroundStyle(.green)
                                }
                                .frame(width: 142, height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                                Text(game.name).font(.system(size: 12, weight: .bold)).lineLimit(1)
                                Text(game.detail).font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
                                Text(game.isContentPackage == true ? "PAQUETE SIN VERIFICAR" : "ARCHIVO SIN VERIFICAR")
                                    .font(.system(size: 8, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(.orange)
                            }
                            .padding(9)
                            .frame(width: 160, alignment: .leading)
                            .background(selectedGame?.id == game.id ? Color.green.opacity(0.13) : Color.white.opacity(0.045))
                            .clipShape(RoundedRectangle(cornerRadius: 17))
                            .overlay(RoundedRectangle(cornerRadius: 17).stroke(selectedGame?.id == game.id ? .green : .white.opacity(0.08), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                selectedID = game.id
                                showControls = true
                            } label: {
                                Label("Controles", systemImage: "gamecontroller")
                            }
                            Button {
                                selectedID = game.id
                                showGameSettings = true
                            } label: {
                                Label("Ajustes", systemImage: "gearshape")
                            }
                            Button {
                                selectedID = game.id
                                importDLCForGameID = game.id
                                showImporter = true
                            } label: {
                                Label("Importar DLC", systemImage: "shippingbox")
                            }
                        }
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

    private var contentSection: some View {
        let packages = games.filter { $0.isContentPackage == true }
        return VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("PAQUETES Y DLC").font(.system(size: 12, weight: .heavy, design: .monospaced)).tracking(2)
                Spacer()
                Text("\(packages.count) ARCHIVOS").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.green)
            }
            if packages.isEmpty {
                Text("Paquetes detectados por extensión. Su contenido y compatibilidad aún no están verificados.")
                    .font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
            } else {
                ForEach(packages) { package in
                    Button { selectedID = package.id } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "shippingbox.fill").font(.system(size: 22)).foregroundStyle(.green)
                                .frame(width: 46, height: 46).background(Color.green.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(package.name).font(.system(size: 12, weight: .bold)).lineLimit(1)
                                Text(package.detail + (package.parentGameID.flatMap { id in games.first(where: { $0.id == id })?.name }.map { " · Para \($0)" } ?? " · Paquete sin verificar")).font(.system(size: 9, design: .monospaced)).foregroundStyle(.white.opacity(0.5))
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.35))
                        }
                        .padding(10).background(selectedGame?.id == package.id ? Color.green.opacity(0.13) : Color.white.opacity(0.045)).clipShape(RoundedRectangle(cornerRadius: 13))
                    }.buttonStyle(.plain)
                }
            }
            Text("Detectar .CON, .LIVE o .PIRS no confirma que sean DLC válido ni permite instalarlos todavía.")
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.45))
        }
    }

    private var selectedPanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("SELECCIÓN ACTUAL").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(.green)
            HStack(spacing: 15) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15).fill(Color.green.opacity(0.14))
                    // Keep artwork neutral until a verified title-ID match is available.
                    Image(systemName: selectedGame?.symbol ?? "gamecontroller.fill")
                        .font(.system(size: 35))
                        .foregroundStyle(.green)
                }
                .frame(width: 86, height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 6) {
                    Text(selectedGame?.name ?? "Sin juego seleccionado").font(.system(size: 17, weight: .bold))
                    Text(selectedGame?.fileURL?.lastPathComponent ?? "Selecciona o importa un archivo")
                        .font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.5)).lineLimit(2)
                    Text(selectedGame?.fileURL == nil ? "SIN ARCHIVO" : "SIN VERIFICAR · NO EJECUTABLE")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced)).foregroundStyle(.orange)
                }
                Spacer(minLength: 0)
            }
            Text("Importar no confirma compatibilidad. El arranque real requiere el motor XeniOS integrado.")
                .font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
        }
        .padding(16)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.green.opacity(0.22), lineWidth: 1))
    }

    private var controlsSheet: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text(selectedGame?.name ?? "Juego").font(.title2.bold())
                Text("Distribución de controles").font(.headline)
                HStack { Label("Stick izquierdo", systemImage: "gamecontroller"); Spacer(); Text("Movimiento").foregroundStyle(.secondary) }
                HStack { Label("Stick derecho", systemImage: "scope"); Spacer(); Text("Cámara").foregroundStyle(.secondary) }
                HStack { Label("A / B / X / Y", systemImage: "circle.grid.2x2"); Spacer(); Text("Botones").foregroundStyle(.secondary) }
                HStack { Label("LB / RB / LT / RT", systemImage: "hand.tap"); Spacer(); Text("Gatillos").foregroundStyle(.secondary) }
                Spacer()
                Text("Distribución de referencia. El mando todavía no está conectado al emulador.").font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("Controles")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { showControls = false } } }
        }
        .preferredColorScheme(.dark)
    }

    private var gameSettingsSheet: some View {
        NavigationView {
            List {
                Section("Biblioteca") {
                    HStack { Text("Juego"); Spacer(); Text(selectedGame?.name ?? "Ninguno").foregroundStyle(.secondary) }
                    HStack { Text("Formato"); Spacer(); Text(selectedGame?.detail ?? "Sin datos").foregroundStyle(.secondary) }
                }
                Section("Emulación") {
                    HStack { Text("Estado"); Spacer(); Text("No disponible todavía").foregroundStyle(.secondary) }
                    HStack { Text("Compatibilidad"); Spacer(); Text("En desarrollo").foregroundStyle(.secondary) }
                }
                Section {
                    Text("Estos ajustes muestran el estado del proyecto; todavía no modifican la ejecución de juegos.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Ajustes")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { showGameSettings = false } } }
        }
        .preferredColorScheme(.dark)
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

    // Broad title-only artwork search was removed because it can return unrelated images.

    private func importFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else { return }
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.lowercased()
            let pathInfo = Xbox360ContentDirectoryScanner.inspect(path: url.path)
            let format: String
            if let pathInfo {
                switch pathInfo.kind {
                case .downloadableContent: format = "DLC · 00000002 · ID \(pathInfo.titleID ?? "?")"
                case .titleUpdate: format = "TITLE UPDATE · ID \(pathInfo.titleID ?? "?")"
                case .savedGame: format = "PARTIDA · ID \(pathInfo.titleID ?? "?")"
                }
            } else {
                let inspection = Xbox360GameFormatInspector.inspect(url: url)
                if inspection.format == .iso {
                    format = inspection.isRecognized
                        ? "ISO · disco detectado; plataforma Xbox 360 sin verificar"
                        : "ISO · extensión detectada; contenido sin verificar"
                } else {
                    format = inspection.detail
                }
            }
            let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            let isDLC = pathInfo?.kind == .downloadableContent
            let isPackage = ["con", "live", "pirs"].contains(ext) || isDLC || pathInfo?.kind == .titleUpdate
            let parentID = isDLC ? importDLCForGameID : nil
            let game = LibraryGame(
                name: url.deletingPathExtension().lastPathComponent,
                detail: format,
                symbol: isPackage ? "shippingbox.fill" : "gamecontroller.fill",
                bookmarkData: bookmark,
                isContentPackage: isPackage,
                parentGameID: parentID
            )
            games.append(game)
            selectedID = game.id
        }
        LibraryStore.save(games)
        importDLCForGameID = nil
    }
}
