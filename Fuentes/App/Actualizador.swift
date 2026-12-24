import AppKit

/// Busca versiones nuevas de Siege en GitHub y, si la persona dice que sí, la baja, la pone en lugar de esta y la
/// vuelve a abrir. Pregunta solo una vez al día (al abrir y después cada hora revisa si ya pasó el día), sin cookies
/// y sin mandar ningún dato. Nunca interrumpe una partida a medias: el aviso espera a que se termine o se deje.
@MainActor
final class Actualizador {
    private let modelo: ModeloApp
    private let ventana: NSWindow
    private let defaults: UserDefaults
    private var temporizador: Timer?
    private var preguntando = false
    /// La versión nueva que espera para ofrecerse, y la que ya se ofreció en esta apertura (con "Después" no insiste).
    private var pendiente: VersionPublicada?
    private var ofrecida: String?
    private var hoja: NSWindow?

    private static let claveEncendido = "buscarActualizaciones"
    private static let claveUltima = "ultimaBusquedaActualizaciones"

    private lazy var sesion: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 20
        c.timeoutIntervalForResource = 300
        c.httpAdditionalHeaders = ["User-Agent": "\(Marca.nombre)/\(Marca.version)", "Accept": "application/vnd.github+json"]
        return URLSession(configuration: c)
    }()

    init(modelo: ModeloApp, ventana: NSWindow, defaults: UserDefaults = .standard) {
        self.modelo = modelo
        self.ventana = ventana
        self.defaults = defaults
    }

    /// Buscar solo. Parte encendido.
    var encendido: Bool {
        get { defaults.object(forKey: Self.claveEncendido) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.claveEncendido) }
    }

    func empezar() {
        guard temporizador == nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in MainActor.assumeIsolated { self?.revisar(aMano: false) } }
        // Cada minuto mira si ya puede ofrecer lo que encontró; cada hora, si ya toca volver a preguntar.
        var vueltas = 0
        temporizador = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                vueltas += 1
                if vueltas % 60 == 0 { self.revisar(aMano: false) }
                self.ofrecerSiSePuede()
            }
        }
    }

    /// Pregunta a GitHub. `aMano` es el menú "Buscar actualizaciones…": pregunta aunque no toque y siempre contesta.
    func revisar(aMano: Bool) {
        guard !preguntando else { return }
        if !aMano, !Versiones.toca(encendido: encendido, ultima: defaults.object(forKey: Self.claveUltima) as? Date, ahora: Date()) {
            return
        }
        preguntando = true
        sesion.dataTask(with: Versiones.urlUltima) { [weak self] datos, respuesta, _ in
            let ok = (respuesta as? HTTPURLResponse)?.statusCode == 200
            let version = ok ? datos.flatMap(Versiones.leer) : nil
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.preguntando = false
                    if ok { self.defaults.set(Date(), forKey: Self.claveUltima) }
                    if let version, Versiones.esMasNueva(version.numero, que: Marca.version) {
                        self.pendiente = version
                        if aMano { self.ofrecida = nil }
                        self.ofrecerSiSePuede()
                    } else if aMano {
                        self.avisar(ok ? "Tienes la última versión" : "No pude revisar",
                                    ok ? "\(Marca.nombre) \(Marca.version) es la versión más nueva."
                                       : "No hubo respuesta de GitHub. Revisa la conexión a internet y vuelve a intentarlo.")
                    }
                }
            }
        }.resume()
    }

    /// Ofrece la versión nueva si hay una y si no se está en medio de una partida.
    private func ofrecerSiSePuede() {
        guard let v = pendiente, ofrecida != v.numero, hoja == nil, ventana.attachedSheet == nil, ventana.isVisible,
              !(modelo.lugar == .partida && modelo.partidaAMedias) else { return }
        ofrecida = v.numero
        let aviso = NSAlert()
        aviso.messageText = "Hay una versión nueva: \(Marca.nombre) \(v.numero)"
        aviso.informativeText = "Tienes la \(Marca.version). Al actualizar, \(Marca.nombre) se cierra un momento y vuelve a abrir. "
            + "Tu personaje, tus puntos y la partida quedan guardados."
        aviso.addButton(withTitle: "Actualizar y reiniciar")
        aviso.addButton(withTitle: "Después")
        aviso.beginSheetModal(for: ventana) { [weak self] r in
            MainActor.assumeIsolated {
                if r == .alertFirstButtonReturn { self?.instalar(v) }
            }
        }
    }

    // MARK: Instalar

    private func instalar(_ v: VersionPublicada) {
        mostrarHoja("Bajando \(Marca.nombre) \(v.numero)…")
        sesion.downloadTask(with: v.descarga) { [weak self] archivo, respuesta, _ in
            let ok = (respuesta as? HTTPURLResponse)?.statusCode == 200
            // El archivo bajado se borra al volver: hay que moverlo antes.
            var zip: URL?
            if ok, let archivo {
                let destino = FileManager.default.temporaryDirectory.appendingPathComponent("Siege-\(UUID().uuidString).zip")
                if (try? FileManager.default.moveItem(at: archivo, to: destino)) != nil { zip = destino }
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let resultado = zip.map { Self.ponerEnLugar(zip: $0, version: v.numero, en: Bundle.main.bundleURL) } ?? .failure(.bajar)
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.cerrarHoja()
                        switch resultado {
                        case .success(let app): Self.reabrir(app)
                        case .failure(let falla): self.fallo(falla, version: v)
                        }
                    }
                }
            }
        }.resume()
    }

    enum Falla: Error {
        case bajar, abrir, revisar, reemplazar
        var texto: String {
            switch self {
            case .bajar: return "No se pudo bajar la versión nueva."
            case .abrir: return "El archivo bajado no se pudo abrir."
            case .revisar: return "Lo que se bajó no es una versión de Siege que se pueda usar."
            case .reemplazar: return "No se pudo poner la versión nueva en lugar de esta."
            }
        }
    }

    /// Descomprime, comprueba que sea Siege, de la versión anunciada y con su firma intacta, y la pone en lugar de esta.
    /// Corre fuera del hilo principal. `actual` es la app que se reemplaza: la que está corriendo.
    nonisolated static func ponerEnLugar(zip: URL, version: String, en actual: URL, borrarZip: Bool = true) -> Result<URL, Falla> {
        let fm = FileManager.default
        defer { if borrarZip { try? fm.removeItem(at: zip) } }
        guard let carpeta = try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: actual, create: true)
        else { return .failure(.reemplazar) }
        defer { try? fm.removeItem(at: carpeta) }
        guard correr("/usr/bin/ditto", ["-x", "-k", zip.path, carpeta.path]) else { return .failure(.abrir) }
        let nueva = carpeta.appendingPathComponent("\(Marca.nombre).app")
        guard let info = NSDictionary(contentsOf: nueva.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == Marca.bundleID,
              let numero = info["CFBundleShortVersionString"] as? String,
              Versiones.partes(numero) == Versiones.partes(version), Versiones.esMasNueva(numero, que: Marca.version),
              correr("/usr/bin/codesign", ["--verify", "--deep", "--strict", nueva.path])
        else { return .failure(.revisar) }
        do {
            _ = try fm.replaceItemAt(actual, withItemAt: nueva)
            return .success(actual)
        } catch {
            return .failure(.reemplazar)
        }
    }

    nonisolated private static func correr(_ programa: String, _ argumentos: [String]) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: programa)
        p.arguments = argumentos
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    /// Se cierra y, apenas termina de cerrarse, abre la versión nueva. Lo guardado ya está guardado: se guarda en cada jugada.
    private static func reabrir(_ app: URL) {
        let pid = ProcessInfo.processInfo.processIdentifier
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while /bin/kill -0 \(pid) 2>/dev/null; do /bin/sleep 0.2; done; /usr/bin/open \"$0\"", app.path]
        try? p.run()
        NSApp.terminate(nil)
    }

    private func fallo(_ falla: Falla, version v: VersionPublicada) {
        let aviso = NSAlert()
        aviso.messageText = "No se pudo actualizar"
        aviso.informativeText = falla.texto + " Tu \(Marca.nombre) \(Marca.version) sigue igual. Puedes bajar la nueva desde su página."
        aviso.addButton(withTitle: "Abrir la página")
        aviso.addButton(withTitle: "Cerrar")
        aviso.beginSheetModal(for: ventana) { r in
            if r == .alertFirstButtonReturn { NSWorkspace.shared.open(v.pagina) }
        }
    }

    private func avisar(_ titulo: String, _ texto: String) {
        guard ventana.attachedSheet == nil else { return }
        let aviso = NSAlert()
        aviso.messageText = titulo
        aviso.informativeText = texto
        aviso.addButton(withTitle: "Listo")
        aviso.beginSheetModal(for: ventana)
    }

    /// Una hoja chica mientras se baja: el texto y un indicador que gira.
    private func mostrarHoja(_ texto: String) {
        let h = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 320, height: 86), styleMask: [.titled], backing: .buffered, defer: false)
        let rueda = NSProgressIndicator(frame: NSRect(x: 24, y: 35, width: 16, height: 16))
        rueda.style = .spinning
        rueda.controlSize = .small
        rueda.startAnimation(nil)
        let rotulo = NSTextField(labelWithString: texto)
        rotulo.frame = NSRect(x: 50, y: 33, width: 250, height: 20)
        h.contentView?.addSubview(rueda)
        h.contentView?.addSubview(rotulo)
        hoja = h
        ventana.beginSheet(h)
    }

    private func cerrarHoja() {
        if let hoja { ventana.endSheet(hoja) }
        hoja = nil
    }
}
