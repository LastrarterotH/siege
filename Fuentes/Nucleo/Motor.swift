import Foundation

/// La conversación con Stockfish. El motor es un programa aparte: se le escribe por un tubo y contesta por otro,
/// con el protocolo UCI. Todas las llamadas que esperan respuesta se hacen desde un solo hilo; `detener` y `cerrar`
/// se pueden llamar desde cualquiera.
final class Motor {
    enum Falla: Error, CustomStringConvertible {
        case noArranca(String)
        case sinRespuesta(String)
        case sinJugada

        var description: String {
            switch self {
            case .noArranca(let que): return "el motor no arranca: \(que)"
            case .sinRespuesta(let que): return "el motor no contestó a tiempo (\(que))"
            case .sinJugada: return "el motor no encontró jugada"
            }
        }
    }

    /// Lo que eligió el motor y lo que tuvo a la vista.
    struct Eleccion: Equatable {
        let jugada: String
        /// Las candidatas que comparó, de mejor a peor. En los niveles sin sorteo viene solo la elegida, si informó puntaje.
        let candidatas: [Candidata]
        /// Cuántos puntos peor que la mejor candidata es la jugada elegida (0 si eligió la mejor o no hubo sorteo).
        var perdida: Int {
            guard let mejor = candidatas.map(\.puntaje).max(), let mia = candidatas.first(where: { $0.jugada == jugada }) else { return 0 }
            return mejor - mia.puntaje
        }
    }

    private let proceso = Process()
    private let haciaMotor = Pipe()
    private let desdeMotor = Pipe()
    private let candado = NSCondition()
    private var lineas: [String] = []
    private var resto = Data()
    private var cerrado = false
    private let escritura = NSLock()
    /// Las opciones ya enviadas: no se repiten si no cambian.
    private var opciones: [String: String] = [:]
    /// Con cuántos hilos juega. El repaso usa uno solo y al volver a jugar se reponen.
    private let hilos: Int

    /// Arranca el motor y espera a que esté listo.
    init(ruta: URL, hilos: Int = 2, memoriaMB: Int = 64) throws {
        self.hilos = max(1, hilos)
        // Si el motor se cae, escribirle no debe tumbar la app.
        signal(SIGPIPE, SIG_IGN)
        proceso.executableURL = ruta
        proceso.standardInput = haciaMotor
        proceso.standardOutput = desdeMotor
        proceso.standardError = FileHandle.nullDevice
        desdeMotor.fileHandleForReading.readabilityHandler = { [weak self] tubo in
            let datos = tubo.availableData
            if datos.isEmpty {
                tubo.readabilityHandler = nil
                self?.terminar()
            } else {
                self?.recibir(datos)
            }
        }
        do { try proceso.run() } catch { throw Falla.noArranca(error.localizedDescription) }
        enviar("uci")
        try esperar("uciok", plazo: 15)
        opcion("Threads", String(self.hilos))
        opcion("Hash", String(max(1, memoriaMB)))
        try listo(plazo: 30)
    }

    deinit { cerrar() }

    // MARK: Tubos

    private func recibir(_ datos: Data) {
        candado.lock()
        resto.append(datos)
        while let salto = resto.firstIndex(of: 0x0A) {
            let linea = String(decoding: resto[resto.startIndex..<salto], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            resto.removeSubrange(resto.startIndex...salto)
            if !linea.isEmpty { lineas.append(linea) }
        }
        candado.broadcast()
        candado.unlock()
    }

    private func terminar() {
        candado.lock()
        cerrado = true
        candado.broadcast()
        candado.unlock()
    }

    /// Escribe una línea al motor.
    func enviar(_ texto: String) {
        escritura.lock()
        defer { escritura.unlock() }
        try? haciaMotor.fileHandleForWriting.write(contentsOf: Data((texto + "\n").utf8))
    }

    /// La próxima línea del motor, o nil si no llega antes del plazo o el motor se cerró.
    func leer(hasta limite: Date) -> String? {
        candado.lock()
        defer { candado.unlock() }
        while lineas.isEmpty {
            if cerrado { return nil }
            if !candado.wait(until: limite) { return lineas.isEmpty ? nil : lineas.removeFirst() }
        }
        return lineas.removeFirst()
    }

    /// Lee hasta la línea que empieza con `prefijo` y devuelve todas las anteriores y esa.
    @discardableResult
    func esperar(_ prefijo: String, plazo: Double) throws -> [String] {
        let limite = Date().addingTimeInterval(plazo)
        var leidas: [String] = []
        while let linea = leer(hasta: limite) {
            leidas.append(linea)
            if linea.hasPrefix(prefijo) { return leidas }
        }
        throw Falla.sinRespuesta(prefijo)
    }

    private func listo(plazo: Double) throws {
        enviar("isready")
        try esperar("readyok", plazo: plazo)
    }

    private func opcion(_ nombre: String, _ valor: String) {
        guard opciones[nombre] != valor else { return }
        opciones[nombre] = valor
        enviar("setoption name \(nombre) value \(valor)")
    }

    /// Si el programa del motor sigue vivo.
    var vivo: Bool {
        candado.lock()
        defer { candado.unlock() }
        return !cerrado && proceso.isRunning
    }

    // MARK: Jugar

    /// Avisa al motor que empieza otra partida: olvida lo que tenía calculado.
    func nuevaPartida() throws {
        enviar("ucinewgame")
        try listo(plazo: 30)
    }

    /// Pide una jugada para la posición a la que se llega desde `fen` con esas jugadas, al nivel indicado.
    /// `dado` entrega números al azar entre 0 y 1 para el sorteo de los niveles bajos.
    func pensar(fen: String, jugadas: [String], nivel: Nivel, dado: () -> Double = { Double.random(in: 0..<1) }) throws -> Eleccion {
        let orden: String
        let plazo: Double
        opcion("Threads", String(hilos))
        switch nivel.modo {
        case .sorteo(let profundidad, let candidatas, _):
            opcion("UCI_LimitStrength", "false")
            opcion("MultiPV", String(max(1, candidatas)))
            orden = "go depth \(max(1, profundidad))"
            plazo = 30
        case .elo(let elo, let ms):
            opcion("MultiPV", "1")
            opcion("UCI_Elo", String(elo))
            opcion("UCI_LimitStrength", "true")
            orden = "go movetime \(ms)"
            plazo = Double(ms) / 1000 + 15
        case .pleno(let ms):
            opcion("UCI_LimitStrength", "false")
            opcion("MultiPV", "1")
            orden = "go movetime \(ms)"
            plazo = Double(ms) / 1000 + 15
        }
        let base = fen == Posicion.fenInicial ? "startpos" : "fen \(fen)"
        enviar("position \(base)" + (jugadas.isEmpty ? "" : " moves " + jugadas.joined(separator: " ")))
        enviar(orden)
        let respuesta = try esperar("bestmove", plazo: plazo)
        guard let ultima = respuesta.last else { throw Falla.sinJugada }
        let partes = ultima.split(separator: " ")
        guard partes.count >= 2, partes[1] != "(none)" else { throw Falla.sinJugada }
        let mejor = String(partes[1])
        let vistas = Self.candidatas(en: respuesta)

        if case .sorteo(_, _, let temperatura) = nivel.modo,
           let elegida = Sorteo.elegir(vistas, temperatura: temperatura, dado: dado()) {
            return Eleccion(jugada: elegida.jugada, candidatas: vistas)
        }
        return Eleccion(jugada: mejor, candidatas: vistas.filter { $0.jugada == mejor })
    }

    // MARK: Repasar

    /// Mira una posición a toda su fuerza: cuál es la mejor jugada, cuánto vale y cuánto vale la segunda.
    /// Usa un solo hilo: a esta profundidad los demás no apuran nada (medido: con cuatro tarda lo mismo o más).
    func mirar(fen: String, jugadas: [String], profundidad: Int = 12) throws -> Vistazo {
        opcion("Threads", "1")
        opcion("UCI_LimitStrength", "false")
        opcion("MultiPV", "2")
        let base = fen == Posicion.fenInicial ? "startpos" : "fen \(fen)"
        enviar("position \(base)" + (jugadas.isEmpty ? "" : " moves " + jugadas.joined(separator: " ")))
        enviar("go depth \(max(1, profundidad))")
        let respuesta = try esperar("bestmove", plazo: 30)
        let vistas = Self.candidatas(en: respuesta)
        guard let primera = vistas.first else { throw Falla.sinJugada }
        return Vistazo(mejor: primera.jugada, puntaje: primera.puntaje, segunda: vistas.count > 1 ? vistas[1].puntaje : nil)
    }

    /// Mira todas las posiciones de una partida, en orden: una más que las jugadas. Antes de cada una pregunta
    /// `sigue`: si contesta que no, deja el repaso y devuelve nil.
    /// Parte por olvidar lo que el motor tenía calculado: así, con un solo hilo, la misma partida da siempre el mismo repaso.
    func repasar(_ partida: Partida, profundidad: Int = 12, sigue: (_ hechas: Int) -> Bool = { _ in true }) throws -> [Vistazo]? {
        try nuevaPartida()
        let fen = partida.inicial.fen
        let hechas = partida.jugadas.map(\.uci)
        var vistazos: [Vistazo] = []
        for (i, p) in partida.posiciones.enumerated() {
            guard sigue(i) else { return nil }
            // Una posición sin jugadas no se le pregunta al motor: es mate o ahogado.
            vistazos.append(try Vistazo.final(de: p) ?? mirar(fen: fen, jugadas: Array(hechas.prefix(i)), profundidad: profundidad))
        }
        return vistazos
    }

    /// Corta la búsqueda en curso: el motor contesta de inmediato con lo mejor que lleva.
    func detener() { enviar("stop") }

    /// Cierra el motor.
    func cerrar() {
        candado.lock()
        let ya = cerrado
        candado.unlock()
        if !ya { enviar("quit") }
        desdeMotor.fileHandleForReading.readabilityHandler = nil
        if proceso.isRunning {
            let limite = Date().addingTimeInterval(1)
            while proceso.isRunning, Date() < limite { usleep(20_000) }
            if proceso.isRunning { proceso.terminate() }
        }
        terminar()
    }

    // MARK: Leer la salida

    /// Saca de las líneas "info" del motor las candidatas de la búsqueda más profunda, de mejor a peor.
    /// Cada línea trae, entre otras cosas, "depth N", "multipv K", "score cp X" o "score mate Y", y "pv jugada…".
    static func candidatas(en lineas: [String]) -> [Candidata] {
        var porPuesto: [Int: (profundidad: Int, candidata: Candidata)] = [:]
        for linea in lineas where linea.hasPrefix("info ") {
            let t = linea.split(separator: " ").map(String.init)
            func despues(_ clave: String) -> String? {
                guard let i = t.firstIndex(of: clave), i + 1 < t.count else { return nil }
                return t[i + 1]
            }
            guard let profundidad = despues("depth").flatMap({ Int($0) }),
                  let jugada = despues("pv"),
                  let i = t.firstIndex(of: "score"), i + 2 < t.count, let valor = Int(t[i + 2]) else { continue }
            let puntaje: Int
            switch t[i + 1] {
            case "cp": puntaje = valor
            // Mate a favor en N: mientras más cerca, mejor. En contra, al revés.
            case "mate": puntaje = valor > 0 ? 100_000 - valor : -100_000 - valor
            default: continue
            }
            let puesto = despues("multipv").flatMap { Int($0) } ?? 1
            porPuesto[puesto] = (profundidad, Candidata(jugada: jugada, puntaje: puntaje))
        }
        guard let fondo = porPuesto.values.map(\.profundidad).max() else { return [] }
        return porPuesto.filter { $0.value.profundidad == fondo }
            .sorted { $0.key < $1.key }
            .map(\.value.candidata)
    }
}
