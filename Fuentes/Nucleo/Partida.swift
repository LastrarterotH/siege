import Foundation

/// Cómo terminó una partida.
enum Final: Equatable {
    case mate(ganador: Bando)
    /// Tablas: al que le toca no le queda jugada legal y no está en jaque.
    case ahogado
    /// Tablas: la misma posición apareció tres veces.
    case repeticion
    /// Tablas: 50 jugadas de cada bando sin capturas ni avances de peón.
    case cincuenta
    /// Tablas: no queda material para dar mate.
    case material
    /// Se acabó el tiempo de un bando y ganó el otro.
    case tiempo(ganador: Bando)
    /// Tablas: se acabó el tiempo de un bando, pero el otro ya no tenía cómo dar mate.
    case tiempoSinMate(cayo: Bando)

    /// Quién ganó, por mate o por tiempo. nil si fueron tablas.
    var ganador: Bando? {
        switch self {
        case .mate(let g), .tiempo(let g): return g
        case .ahogado, .repeticion, .cincuenta, .material, .tiempoSinMate: return nil
        }
    }
}

/// Una partida: la posición de partida, las jugadas hechas y cómo va.
struct Partida: Equatable {
    let inicial: Posicion
    private(set) var jugadas: [Jugada] = []
    /// Cada jugada en notación algebraica, en el mismo orden que `jugadas`.
    private(set) var anotadas: [String] = []
    /// La posición antes de cada jugada y, al final, la actual.
    private(set) var posiciones: [Posicion]
    private(set) var final: Final?
    private var legalesAhora: [Jugada] = []
    /// A quién se le acabó el tiempo, si se jugó con reloj y a alguien se le acabó.
    private(set) var bandera: Bando?

    init(desde inicial: Posicion = .inicial) {
        self.inicial = inicial
        posiciones = [inicial]
        revisar()
    }

    var actual: Posicion { posiciones[posiciones.count - 1] }
    var ultima: Jugada? { jugadas.last }
    var enCurso: Bool { final == nil }
    /// Las jugadas que se pueden hacer ahora. Ninguna si la partida terminó.
    var jugables: [Jugada] { final == nil ? legalesAhora : [] }

    /// Hace una jugada si es legal. Devuelve si la hizo.
    @discardableResult
    mutating func jugar(_ j: Jugada) -> Bool {
        guard final == nil, legalesAhora.contains(j) else { return false }
        let antes = actual
        anotadas.append(antes.notacion(j))
        jugadas.append(j)
        posiciones.append(antes.mover(j))
        revisar()
        return true
    }

    /// A ese bando se le acabó el tiempo: la partida termina. No hace nada si ya había terminado.
    mutating func caerBandera(_ b: Bando) {
        guard final == nil else { return }
        bandera = b
        revisar()
    }

    /// Quita la última jugada y la devuelve.
    @discardableResult
    mutating func deshacer() -> Jugada? {
        bandera = nil
        guard let j = jugadas.popLast() else { return nil }
        anotadas.removeLast()
        posiciones.removeLast()
        revisar()
        return j
    }

    private mutating func revisar() {
        let p = actual
        legalesAhora = p.legales()
        if let b = bandera {
            final = p.sinManeraDeDarMate(b.rival) ? .tiempoSinMate(cayo: b) : .tiempo(ganador: b.rival)
        } else if legalesAhora.isEmpty {
            final = p.enJaque ? .mate(ganador: p.turno.rival) : .ahogado
        } else if p.materialInsuficiente {
            final = .material
        } else if p.medias >= 100 {
            final = .cincuenta
        } else if posiciones.filter({ $0.clave == p.clave }).count >= 3 {
            final = .repeticion
        } else {
            final = nil
        }
    }

    // MARK: Guardar

    /// Lo que se guarda de una partida para retomarla: de dónde partió y las jugadas, en el texto del motor.
    struct Guardada: Codable, Equatable {
        var fen: String
        var jugadas: [String]
        /// A quién se le acabó el tiempo. Falta en las partidas sin reloj y en las guardadas antes de que existiera.
        var bandera: Int? = nil
    }

    var guardada: Guardada { Guardada(fen: inicial.fen, jugadas: jugadas.map(\.uci), bandera: bandera?.rawValue) }

    /// Rehace una partida guardada. Devuelve nil si algo no calza (una posición ilegible, una jugada ilegal).
    init?(_ g: Guardada) {
        guard let inicial = Posicion(fen: g.fen) else { return nil }
        self.init(desde: inicial)
        for texto in g.jugadas {
            guard let j = Jugada(uci: texto), jugar(j) else { return nil }
        }
        if let b = g.bandera.flatMap(Bando.init(rawValue:)) { caerBandera(b) }
    }
}
