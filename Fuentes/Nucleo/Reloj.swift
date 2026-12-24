import Foundation

// El reloj de torneo: los tres ritmos oficiales de la FIDE y el tiempo que le queda a cada bando.
// Aquí no hay temporizador ni interfaz: a este reloj se le dice cuánto pasó. Se prueba solo.

/// Un ritmo de juego oficial.
enum Ritmo: String, Codable, CaseIterable, Identifiable {
    /// El de las Olimpiadas: 90 minutos para 40 jugadas y después 30 minutos más, con 30 segundos por jugada.
    case clasico
    /// El del Mundial de ajedrez rápido: 15 minutos, con 10 segundos por jugada.
    case rapido
    /// El del Mundial de relámpago: 3 minutos, con 2 segundos por jugada.
    case relampago

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .clasico: return "Clásico"
        case .rapido: return "Rápido"
        case .relampago: return "Relámpago"
        }
    }

    /// El tiempo de partida, en segundos.
    var base: Double {
        switch self {
        case .clasico: return 90 * 60
        case .rapido: return 15 * 60
        case .relampago: return 3 * 60
        }
    }

    /// Lo que se suma por cada jugada, desde la primera, en segundos.
    var porJugada: Double {
        switch self {
        case .clasico: return 30
        case .rapido: return 10
        case .relampago: return 2
        }
    }

    /// El control de tiempo: al completar tantas jugadas se suman tantos segundos.
    var control: (jugadas: Int, extra: Double)? { self == .clasico ? (40, 30 * 60) : nil }

    /// Los minutos de partida: lo que se lee en el botón.
    var minutos: String { "\(Int(base) / 60) min" }

    /// Cómo es, en una línea corta.
    var detalle: String { "\(Int(base) / 60) min + \(Int(porJugada)) s por jugada" }
}

struct Reloj: Codable, Equatable {
    let ritmo: Ritmo
    private var blancas: Double
    private var negras: Double
    /// Cuántas jugadas completó cada bando: hace falta para el control del ritmo clásico.
    private var hechasBlancas = 0
    private var hechasNegras = 0

    /// Los segundos por jugada valen desde la primera: el reloj parte con ellos ya sumados (15:10, no 15:00).
    init(_ ritmo: Ritmo) {
        self.ritmo = ritmo
        blancas = ritmo.base + ritmo.porJugada
        negras = blancas
    }

    /// Los segundos que le quedan a un bando.
    func restante(_ b: Bando) -> Double { b == .blancas ? blancas : negras }

    /// A ese bando se le acabó el tiempo.
    func cayo(_ b: Bando) -> Bool { restante(b) <= 0 }

    /// Pasaron tantos segundos con el turno de ese bando.
    mutating func correr(_ b: Bando, _ segundos: Double) {
        guard segundos > 0 else { return }
        poner(b, max(0, restante(b) - segundos))
    }

    /// Ese bando completó una jugada: se le suman sus segundos y, si llegó al control, el tiempo del segundo período.
    mutating func completar(_ b: Bando) {
        let hechas = (b == .blancas ? hechasBlancas : hechasNegras) + 1
        if b == .blancas { hechasBlancas = hechas } else { hechasNegras = hechas }
        var suma = ritmo.porJugada
        if let c = ritmo.control, hechas == c.jugadas { suma += c.extra }
        poner(b, restante(b) + suma)
    }

    private mutating func poner(_ b: Bando, _ segundos: Double) {
        if b == .blancas { blancas = segundos } else { negras = segundos }
    }

    /// Los segundos que se muestran. Se redondea hacia arriba: el 0:00 aparece recién cuando se acabó.
    static func visibles(_ segundos: Double) -> Int { Int(max(0, segundos).rounded(.up)) }

    /// "3:02", "15:10", "1:30:30".
    static func texto(_ segundos: Int) -> String {
        let h = segundos / 3600, m = segundos / 60 % 60, s = segundos % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}

extension Posicion {
    /// Si a `bando` no le queda ninguna manera de dar mate, por mal que juegue el otro. Decide si una bandera caída es
    /// derrota o tablas (artículo 6.9 de las Leyes del Ajedrez). Mira las piezas que quedan, no si la posición está trabada.
    func sinManeraDeDarMate(_ bando: Bando) -> Bool {
        var propias: [Tipo] = [], ajenas: [Tipo] = []
        var coloresDeAlfil = Set<Bool>()
        for i in 0..<64 {
            guard let pieza = self[Casilla(i)], pieza.tipo != .rey else { continue }
            if pieza.bando == bando { propias.append(pieza.tipo) } else { ajenas.append(pieza.tipo) }
            if pieza.tipo == .alfil { coloresDeAlfil.insert(Casilla(i).esClara) }
        }
        if propias.isEmpty { return true }
        // Un caballo solo necesita que una pieza del otro le tape la salida a su propio rey: con una dama no alcanza.
        if propias == [.caballo] { return ajenas.allSatisfy { $0 == .dama } }
        // Alfiles de un solo color: hace falta un peón, un caballo o un alfil del otro color que tape.
        if propias.allSatisfy({ $0 == .alfil }) {
            return coloresDeAlfil.count == 1 && !ajenas.contains(.peon) && !ajenas.contains(.caballo)
        }
        return false
    }
}
