import Foundation

// Las medallas: hitos que se ganan una sola vez y quedan para siempre en el álbum. Unas salen de algo que pasó
// en una partida (el primer jaque, la primera dama capturada); otras, de contar (diez partidas, los ocho rivales).

/// Lo que se ve dentro de la medalla.
enum Emblema: Equatable {
    case pieza(Tipo, Bando)
    case numero(String)
    case estrella
}

/// Una partida terminada, con lo que hace falta para decidir una medalla.
struct PartidaTerminada {
    let partida: Partida
    let humano: Bando
    let deshizo: Bool

    var gano: Bool { partida.final?.ganador == humano }

    /// Si se logró algo que se puede escribir como regla de un reto.
    func logro(_ regla: Regla) -> Bool {
        Reto(id: "", nivel: 0, texto: "", pista: "", regla: regla).estado(en: partida, humano: humano, deshizo: deshizo) == .logrado
    }
}

struct Medalla: Identifiable {
    enum Como {
        /// Se gana al terminar una partida en que pasó eso.
        case partida((PartidaTerminada) -> Bool)
        /// Se tiene en cuanto el perfil llega a eso. No se guarda: se mira cada vez.
        case cuenta((Perfil) -> Bool)
    }

    let id: String
    let nombre: String
    /// Cómo se gana, dicho para quien juega.
    let texto: String
    let emblema: Emblema
    let como: Como
}

enum Medallas {
    /// En el orden del álbum: de lo primero que pasa a lo que cuesta más.
    static let todas: [Medalla] = [
        Medalla(id: "primera", nombre: "Primera partida", texto: "Juega una partida hasta el final.",
                emblema: .pieza(.peon, .blancas), como: .cuenta { $0.partidas >= 1 }),
        Medalla(id: "jaque", nombre: "Primer jaque", texto: "Dale jaque al rey del rival.",
                emblema: .pieza(.caballo, .blancas), como: .partida { $0.logro(.jaque) }),
        Medalla(id: "enroque", nombre: "Rey a salvo", texto: "Enroca en una partida.",
                emblema: .pieza(.torre, .blancas), como: .partida { $0.logro(.sacar(caballos: 0, alfiles: 0, enroque: true, en: nil)) }),
        Medalla(id: "cazadama", nombre: "Cazadama", texto: "Captura la dama del rival.",
                emblema: .pieza(.dama, .negras), como: .partida { $0.logro(.capturar(.dama)) }),
        Medalla(id: "corona", nombre: "Coronación", texto: "Lleva un peón hasta el final.",
                emblema: .pieza(.dama, .blancas), como: .partida { $0.logro(.coronar) }),
        Medalla(id: "mate", nombre: "Jaque mate", texto: "Gana tu primera partida.",
                emblema: .pieza(.rey, .negras), como: .cuenta { $0.victorias >= 1 }),
        Medalla(id: "negras", nombre: "Con negras", texto: "Gana una partida jugando con negras.",
                emblema: .pieza(.peon, .negras), como: .partida { $0.gano && $0.humano == .negras }),
        Medalla(id: "firme", nombre: "Mano firme", texto: "Gana sin deshacer ninguna jugada.",
                emblema: .pieza(.alfil, .blancas), como: .partida { $0.gano && !$0.deshizo }),
        Medalla(id: "diez", nombre: "Diez partidas", texto: "Juega diez partidas hasta el final.",
                emblema: .numero("10"), como: .cuenta { $0.partidas >= 10 }),
        Medalla(id: "cinco", nombre: "Cinco victorias", texto: "Gana cinco partidas.",
                emblema: .numero("5"), como: .cuenta { $0.victorias >= 5 }),
        Medalla(id: "racha3", nombre: "Tres días", texto: "Cumple el reto del día 3 días seguidos.",
                emblema: .numero("3"), como: .cuenta { $0.mejorRacha >= 3 }),
        Medalla(id: "racha7", nombre: "Una semana", texto: "Cumple el reto del día 7 días seguidos.",
                emblema: .numero("7"), como: .cuenta { $0.mejorRacha >= 7 }),
        Medalla(id: "medio", nombre: "Medio castillo", texto: "Vence a cuatro rivales.",
                emblema: .pieza(.torre, .negras), como: .cuenta { $0.vencidos.count >= 4 }),
        Medalla(id: "castillo", nombre: "Castillo tomado", texto: "Vence a los ocho rivales.",
                emblema: .pieza(.rey, .blancas), como: .cuenta { $0.vencidos.count >= 8 }),
        Medalla(id: "estrellas", nombre: "Las 24 estrellas", texto: "Logra todos los retos del castillo.",
                emblema: .estrella, como: .cuenta { $0.totalDeEstrellas >= Retos.todos.count }),
    ]

    static func medalla(_ id: String) -> Medalla? { todas.first { $0.id == id } }
}

extension Perfil {
    /// Guarda las medallas que dejó una partida terminada. Devuelve las nuevas, en el orden del álbum,
    /// contando también las que se tienen recién ahora por la cuenta (la décima partida, el cuarto rival).
    /// `antes` son las medallas que tenía antes de cobrar la partida.
    mutating func ganarMedallas(de jugada: PartidaTerminada, antes: Set<String>) -> [Medalla] {
        for m in Medallas.todas {
            if case .partida(let paso) = m.como, paso(jugada) { ganarMedalla(m.id) }
        }
        let ahora = medallas
        return Medallas.todas.filter { ahora.contains($0.id) && !antes.contains($0.id) }
    }
}

extension Medalla: Equatable {
    static func == (a: Medalla, b: Medalla) -> Bool { a.id == b.id }
}
