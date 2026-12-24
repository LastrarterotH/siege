import Foundation

/// Cómo decide el rival en un nivel.
enum Modo: Equatable {
    /// Mira pocas jugadas hacia adelante, pide al motor varias candidatas con su puntaje y sortea entre ellas:
    /// mientras más alta la temperatura, más seguido elige una peor. Es la forma de jugar por debajo del piso de Stockfish.
    /// - profundidad: medias jugadas que mira el motor.
    /// - candidatas: cuántas jugadas compara.
    /// - temperatura: en centésimas de peón. Una jugada que pierde `temperatura` puntos sale 2,7 veces menos que la mejor.
    case sorteo(profundidad: Int, candidatas: Int, temperatura: Double)
    /// Stockfish con su propio límite de fuerza, en puntos Elo de su escala, y un tiempo por jugada en milisegundos.
    case elo(Int, ms: Int)
    /// Stockfish sin límite, con un tiempo por jugada en milisegundos.
    case pleno(ms: Int)
}

/// Un nivel de dificultad del rival.
struct Nivel: Equatable, Identifiable {
    let numero: Int
    /// Cómo juega, en pocas palabras, para ponerlo al lado del número.
    let nombre: String
    let modo: Modo

    var id: Int { numero }

    /// Los ocho niveles, del más flojo al más fuerte. La escala es para quien recién empieza: el último rival es un
    /// aficionado firme, no un maestro. Stockfish no baja de Elo 1320 con su propio límite de fuerza: los cinco
    /// primeros niveles juegan por debajo de ese piso con el sorteo, y los tres últimos usan el límite del motor,
    /// de a pasos cortos. El orden está medido con partidas entre niveles vecinos (herramientas/torneo.sh): cada uno
    /// le gana al anterior. Si se cambia una receta, hay que volver a medir.
    static let todos: [Nivel] = [
        Nivel(numero: 1, nombre: "recién aprende", modo: .sorteo(profundidad: 1, candidatas: 14, temperatura: 600)),
        Nivel(numero: 2, nombre: "principiante", modo: .sorteo(profundidad: 1, candidatas: 12, temperatura: 300)),
        Nivel(numero: 3, nombre: "ya sabe mover", modo: .sorteo(profundidad: 1, candidatas: 12, temperatura: 160)),
        Nivel(numero: 4, nombre: "juega de vez en cuando", modo: .sorteo(profundidad: 2, candidatas: 10, temperatura: 170)),
        Nivel(numero: 5, nombre: "juega seguido", modo: .sorteo(profundidad: 2, candidatas: 10, temperatura: 110)),
        Nivel(numero: 6, nombre: "aficionado", modo: .elo(1320, ms: 150)),
        Nivel(numero: 7, nombre: "aficionado firme", modo: .elo(1450, ms: 150)),
        Nivel(numero: 8, nombre: "el más fuerte del castillo", modo: .elo(1580, ms: 200)),
    ]

    static let porDefecto = 3

    /// El nivel con ese número; fuera de rango, el más cercano.
    static func numero(_ n: Int) -> Nivel { todos[max(1, min(todos.count, n)) - 1] }
}

/// Una jugada que el motor consideró, con su puntaje en centésimas de peón desde el punto de vista de quien mueve.
struct Candidata: Equatable {
    let jugada: String
    let puntaje: Int
}

/// El sorteo de los niveles bajos.
enum Sorteo {
    /// Ningún puntaje pesa más que esto, ni un mate: para el sorteo, ganar una dama y dar mate son "muy bueno" los dos.
    static let tope = 1500

    /// Con qué probabilidad sale cada candidata: la mejor pesa 1 y cada `temperatura` puntos de desventaja dividen el peso por e.
    static func probabilidades(_ candidatas: [Candidata], temperatura: Double) -> [Double] {
        guard !candidatas.isEmpty else { return [] }
        let puntajes = candidatas.map { Double(max(-tope, min(tope, $0.puntaje))) }
        let mejor = puntajes.max() ?? 0
        let t = max(1, temperatura)
        let pesos = puntajes.map { exp(($0 - mejor) / t) }
        let suma = pesos.reduce(0, +)
        return pesos.map { $0 / suma }
    }

    /// Elige una candidata. `dado` es un número al azar entre 0 y 1; con el mismo dado, sale la misma.
    static func elegir(_ candidatas: [Candidata], temperatura: Double, dado: Double) -> Candidata? {
        guard !candidatas.isEmpty else { return nil }
        let p = probabilidades(candidatas, temperatura: temperatura)
        var acumulado = 0.0
        for (i, c) in candidatas.enumerated() {
            acumulado += p[i]
            if dado < acumulado { return c }
        }
        return candidatas.last
    }
}
