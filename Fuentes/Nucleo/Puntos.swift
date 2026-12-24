import Foundation

// Los puntos que se ganan jugando: qué se premia, cuánto vale y cómo se cuenta una partida.

extension Tipo: Codable {}

/// Algo que se hizo bien y da puntos.
enum Logro: Equatable, Codable {
    case captura(Tipo), jaque, enroque, coronacion, mate
    case victoria(nivel: Int), primeraVictoria(nivel: Int), sinDeshacer
    case tablas(nivel: Int), derrota
    /// Un reto logrado por primera vez.
    case estrella
    /// El reto del día, la primera vez que se cumple ese día.
    case retoDelDia
}

extension Logro {
    var puntos: Int {
        switch self {
        case .captura(let t):
            switch t {
            case .peon: return 5
            case .caballo, .alfil: return 15
            case .torre: return 25
            case .dama: return 45
            case .rey: return 0
            }
        case .jaque: return 5
        case .enroque: return 10
        case .coronacion: return 20
        case .mate: return 50
        case .victoria(let n): return 40 + 20 * n
        case .primeraVictoria(let n): return 50 * n
        case .sinDeshacer: return 30
        case .tablas(let n): return 20 + 5 * n
        case .derrota: return 10
        case .estrella: return Retos.puntosPorEstrella
        case .retoDelDia: return RetoDelDia.puntos
        }
    }

    /// Lo que se le dice a quien juega, corto y claro.
    var texto: String {
        switch self {
        case .captura(let t):
            switch t {
            case .peon: return "Capturaste un peón"
            case .caballo: return "Capturaste un caballo"
            case .alfil: return "Capturaste un alfil"
            case .torre: return "Capturaste una torre"
            case .dama: return "Capturaste la dama"
            case .rey: return "Capturaste un rey"
            }
        case .jaque: return "Diste jaque"
        case .enroque: return "Te enrocaste"
        case .coronacion: return "Coronaste un peón"
        case .mate: return "¡Jaque mate!"
        case .victoria: return "Ganaste la partida"
        case .primeraVictoria: return "Primera victoria contra este rival"
        case .sinDeshacer: return "Sin deshacer ninguna jugada"
        case .tablas: return "Empataste"
        case .derrota: return "Jugaste hasta el final"
        case .estrella: return "Estrella nueva"
        case .retoDelDia: return "Reto del día"
        }
    }
}

enum Puntos {
    /// Los logros de una jugada de quien movió en `antes`. `despues` es la posición que quedó.
    /// Orden: captura, enroque, coronación, y al final jaque o mate (si es mate, no se cuenta el jaque).
    static func logros(de jugada: Jugada, antes: Posicion, despues: Posicion) -> [Logro] {
        var lista: [Logro] = []
        let movida = antes[jugada.desde]
        if let capturada = antes[jugada.hasta] {
            lista.append(.captura(capturada.tipo))
        } else if movida?.tipo == .peon && jugada.desde.columna != jugada.hasta.columna {
            lista.append(.captura(.peon))   // al paso: el peón sale en diagonal a una casilla vacía
        }
        if movida?.tipo == .rey && abs(jugada.desde.columna - jugada.hasta.columna) == 2 { lista.append(.enroque) }
        if jugada.corona != nil { lista.append(.coronacion) }
        if despues.enJaque {
            lista.append(despues.legales().isEmpty ? .mate : .jaque)
        }
        return lista
    }

    /// Los logros del final de la partida, según cómo terminó y cómo jugó la persona.
    static func cierre(final: Final, humano: Bando, nivel: Int, deshizo: Bool, yaVencido: Bool) -> [Logro] {
        switch final {
        case .mate(let ganador), .tiempo(let ganador):
            guard ganador == humano else { return [.derrota] }
            var lista: [Logro] = [.victoria(nivel: nivel)]
            if !yaVencido { lista.append(.primeraVictoria(nivel: nivel)) }
            if !deshizo { lista.append(.sinDeshacer) }
            return lista
        case .ahogado, .repeticion, .cincuenta, .material, .tiempoSinMate:
            return [.tablas(nivel: nivel)]
        }
    }
}

/// Los logros de una partida y su suma.
struct Marcador: Equatable, Codable {
    private(set) var logros: [Logro] = []

    var total: Int { logros.reduce(0) { $0 + $1.puntos } }

    mutating func anotar(_ nuevos: [Logro]) { logros.append(contentsOf: nuevos) }

    /// Los logros iguales juntos, en el orden en que aparecieron por primera vez.
    var agrupados: [(texto: String, veces: Int, puntos: Int)] {
        var lista: [(logro: Logro, veces: Int)] = []
        for l in logros {
            if let i = lista.firstIndex(where: { $0.logro == l }) { lista[i].veces += 1 } else { lista.append((l, 1)) }
        }
        return lista.map { ($0.logro.texto, $0.veces, $0.logro.puntos * $0.veces) }
    }
}

extension Partida {
    /// Las piezas que `bando` le lleva capturadas al otro, de la que vale menos a la que vale más. Al paso cuenta
    /// como peón.
    func capturadas(por bando: Bando) -> [Tipo] {
        var lista: [Tipo] = []
        for (i, j) in jugadas.enumerated() where i + 1 < posiciones.count && posiciones[i].turno == bando {
            let antes = posiciones[i]
            if let cae = antes[j.hasta] {
                lista.append(cae.tipo)
            } else if antes[j.desde]?.tipo == .peon, j.desde.columna != j.hasta.columna {
                lista.append(.peon)
            }
        }
        return lista.sorted { $0.rawValue < $1.rawValue }
    }

    /// Cuánto material de más tiene `bando` en el tablero: negativo si va abajo. Una coronación también cuenta.
    func ventaja(de bando: Bando) -> Int { actual.material(de: bando) - actual.material(de: bando.rival) }
}
