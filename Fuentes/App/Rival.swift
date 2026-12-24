import Foundation

/// El rival: Stockfish corriendo aparte. Recibe pedidos desde la interfaz, los atiende de a uno en su propia cola
/// y avisa en el hilo principal. Si el motor se cae, el pedido siguiente lo vuelve a arrancar.
final class Rival {
    private let ruta: URL
    private let cola = DispatchQueue(label: "local.siege.motor", qos: .userInitiated)
    private let candado = NSLock()
    /// El motor en uso. Se cambia solo desde `cola`; `cancelar` lo lee con el candado.
    private var motor: Motor?

    init(ruta: URL) { self.ruta = ruta }

    /// La memoria que se le da al motor, en MB. Las muestras del repaso usan la misma, para que salga igual que en la app.
    static let memoriaMB = 128

    /// Dónde está Stockfish: dentro de la app o, al desarrollar, en el proyecto o en Homebrew.
    static func rutaDelMotor() -> URL? {
        var candidatas: [URL] = []
        if let dentro = Bundle.main.url(forAuxiliaryExecutable: "stockfish") { candidatas.append(dentro) }
        candidatas.append(URL(fileURLWithPath: "Recursos/Motor/stockfish"))
        candidatas.append(URL(fileURLWithPath: "/opt/homebrew/opt/stockfish/bin/stockfish"))
        return candidatas.first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    private func vigente() throws -> Motor {
        if let m = motor, m.vivo { return m }
        motor?.cerrar()
        let nucleos = ProcessInfo.processInfo.activeProcessorCount
        let nuevo = try Motor(ruta: ruta, hilos: max(1, min(4, nucleos / 2)), memoriaMB: Self.memoriaMB)
        candado.lock()
        motor = nuevo
        candado.unlock()
        return nuevo
    }

    /// Arranca el motor antes de que haga falta, para que la primera jugada no espere.
    func preparar() {
        cola.async { _ = try? self.vigente() }
    }

    /// Pide la jugada del rival. `alTerminar` llega en el hilo principal, nunca antes de `esperaMinima` segundos:
    /// una respuesta instantánea se siente brusca.
    func pedir(fen: String, jugadas: [String], nivel: Nivel, esperaMinima: Double,
               alTerminar: @escaping (Result<String, Error>) -> Void) {
        cola.async {
            let inicio = Date()
            let resultado: Result<String, Error>
            do {
                let eleccion = try self.vigente().pensar(fen: fen, jugadas: jugadas, nivel: nivel)
                resultado = .success(eleccion.jugada)
            } catch {
                // Un motor que falló no se reutiliza.
                self.candado.lock()
                let roto = self.motor
                self.motor = nil
                self.candado.unlock()
                roto?.cerrar()
                resultado = .failure(error)
            }
            let falta = esperaMinima - Date().timeIntervalSince(inicio)
            if falta > 0 { Thread.sleep(forTimeInterval: falta) }
            DispatchQueue.main.async { alTerminar(resultado) }
        }
    }

    // MARK: Repasar

    /// Cada repaso lleva un número: `cortarRepaso` lo cambia y el repaso en curso se da cuenta antes de la posición siguiente.
    private var repasos = 0

    private func repasoVigente(_ n: Int) -> Bool {
        candado.lock()
        defer { candado.unlock() }
        return n == repasos
    }

    /// Mira una partida terminada, posición por posición y a toda su fuerza. `avance` va de 0 a 1. Los dos avisos
    /// llegan en el hilo principal; `alTerminar` trae nil si el repaso se cortó o el motor falló.
    func repasar(_ partida: Partida, avance: @escaping (Double) -> Void, alTerminar: @escaping ([Vistazo]?) -> Void) {
        candado.lock()
        repasos += 1
        let este = repasos
        candado.unlock()
        cola.async {
            var vistazos: [Vistazo]?
            do {
                let total = Double(partida.posiciones.count)
                vistazos = try self.vigente().repasar(partida) { hechas in
                    guard self.repasoVigente(este) else { return false }
                    DispatchQueue.main.async { avance(Double(hechas) / total) }
                    return true
                }
            } catch {
                self.candado.lock()
                let roto = self.motor
                self.motor = nil
                self.candado.unlock()
                roto?.cerrar()
            }
            // Si se cortó durante la última posición, esa quedó a medio mirar: no sirve.
            if !self.repasoVigente(este) { vistazos = nil }
            DispatchQueue.main.async { alTerminar(vistazos) }
        }
    }

    /// Deja el repaso en curso: la búsqueda de ahora se corta y las posiciones que faltaban ya no se miran.
    func cortarRepaso() {
        candado.lock()
        repasos += 1
        let m = motor
        candado.unlock()
        m?.detener()
    }

    /// Corta la búsqueda en curso. La respuesta llega igual; quien la pidió decide si todavía le sirve.
    func cancelar() {
        candado.lock()
        let m = motor
        candado.unlock()
        m?.detener()
    }

    /// Avisa que empieza otra partida.
    func nuevaPartida() {
        cola.async { try? self.motor?.nuevaPartida() }
    }

    func cerrar() {
        candado.lock()
        let m = motor
        motor = nil
        candado.unlock()
        m?.cerrar()
    }
}
