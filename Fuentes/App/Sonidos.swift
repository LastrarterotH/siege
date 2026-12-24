import AVFoundation

/// Los sonidos del juego: cortos, suaves y de instrumentos de verdad (madera, marimba, vibráfono, celesta y arpa).
/// Parten apagados: se encienden en el menú Partida. De dónde salen está en Recursos/Sonidos/CREDITOS.md.
enum Sonido: String, CaseIterable {
    /// Una pieza propia llega a su casilla.
    case mover
    /// Juega el rival: la misma madera, más grave.
    case moverRival = "mover-rival"
    case captura, jaque
    /// Un reto logrado.
    case estrella
    case victoria, derrota, tablas
    /// Algo nuevo para el personaje.
    case premio
}

/// Los sonidos suenan con un motor de audio propio, en su propia cola: así nunca frenan la interfaz.
/// Con `AVAudioPlayer`, cada `play()` despertaba la salida de audio en el hilo principal y tardaba entre 30 y
/// 480 milésimas (medido en este Mac, diciembre de 2026): la pieza soltada se quedaba quieta ese rato.
/// El motor queda encendido mientras se juega (medio por ciento de un núcleo, medido) y se apaga solo tras
/// dos minutos sin sonar; al volver, arranca en su cola, sin esperar a nadie.
enum Sonidos {
    @MainActor private static var faltan = Set<Sonido>()
    /// En los ensayos nada suena: solo se anota qué se habría tocado.
    @MainActor static var mudo = false
    @MainActor static var pedidos: [Sonido] = []

    /// Todo lo del motor pasa en esta cola, una cosa a la vez.
    private static let cola = DispatchQueue(label: "local.siege.sonidos", qos: .userInteractive)
    nonisolated(unsafe) private static var motor: AVAudioEngine?
    nonisolated(unsafe) private static var voces: [AVAudioPlayerNode] = []
    nonisolated(unsafe) private static var siguiente = 0
    nonisolated(unsafe) private static var buffers: [Sonido: AVAudioPCMBuffer] = [:]
    nonisolated(unsafe) private static var ultimo = Date.distantPast
    /// Cuántas voces pueden sonar a la vez: la jugada propia y la del rival se pueden pisar.
    private static let cuantasVoces = 3
    private static let volumen: Float = 0.7
    private static let apagarTras: TimeInterval = 120

    /// La carpeta de los sonidos dentro de la app.
    private static var carpeta: URL? { Bundle.main.resourceURL?.appendingPathComponent("Sonidos", isDirectory: true) }

    /// Toca un sonido. Vuelve enseguida: el sonido sale desde su cola. Si falta el archivo, no hace nada.
    @MainActor static func tocar(_ s: Sonido) {
        if mudo {
            pedidos.append(s)
            return
        }
        guard !faltan.contains(s) else { return }
        cola.async {
            guard encender(), let buffer = cargar(s) else { return }
            let voz = voces[siguiente % voces.count]
            siguiente += 1
            voz.scheduleBuffer(buffer, at: nil, options: .interrupts)
            if !voz.isPlaying { voz.play() }
            ultimo = Date()
            programarApagado()
        }
    }

    /// Deja el motor encendido y los sonidos leídos, para que el primero no llegue tarde. No espera: lo hace en su cola.
    @MainActor static func preparar() {
        guard !mudo else { return }
        cola.async {
            for s in Sonido.allCases { _ = cargar(s) }
            if encender() { ultimo = Date(); programarApagado() }
        }
    }

    // MARK: En la cola

    private static func cargar(_ s: Sonido) -> AVAudioPCMBuffer? {
        if let ya = buffers[s] { return ya }
        guard let url = carpeta?.appendingPathComponent(s.rawValue + ".wav"),
              let archivo = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: archivo.processingFormat, frameCapacity: AVAudioFrameCount(archivo.length)),
              (try? archivo.read(into: buffer)) != nil else {
            DispatchQueue.main.async { MainActor.assumeIsolated { _ = faltan.insert(s) } }
            return nil
        }
        buffers[s] = buffer
        return buffer
    }

    /// Enciende el motor si está apagado. Si cambió la salida de audio (otros audífonos), el sistema lo detiene:
    /// aquí vuelve a arrancar.
    private static func encender() -> Bool {
        if let motor, motor.isRunning { return true }
        if motor == nil {
            guard let formato = cargar(.mover)?.format else { return false }
            let nuevo = AVAudioEngine()
            for _ in 0..<cuantasVoces {
                let voz = AVAudioPlayerNode()
                nuevo.attach(voz)
                nuevo.connect(voz, to: nuevo.mainMixerNode, format: formato)
                voces.append(voz)
            }
            nuevo.mainMixerNode.outputVolume = volumen
            motor = nuevo
        }
        guard let motor else { return false }
        do {
            try motor.start()
            return true
        } catch {
            return false
        }
    }

    /// Apaga el motor cuando lleva un rato sin sonar: con la app quieta no gasta nada.
    private static func programarApagado() {
        cola.asyncAfter(deadline: .now() + apagarTras + 1) {
            guard let motor, motor.isRunning, Date().timeIntervalSince(ultimo) >= apagarTras else { return }
            for voz in voces { voz.stop() }
            motor.stop()
        }
    }
}
