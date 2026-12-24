import Foundation

// Quién ataca a quién y qué piezas están en peligro. Es geometría pura: no mira de quién es el turno
// ni si una pieza está clavada. Sirve para avisarle a quien juega que una pieza suya está colgada.

extension Tipo {
    /// Cuánto vale la pieza para contar material. El rey no se cuenta: vale tanto que nunca se cambia.
    var valor: Int {
        switch self {
        case .peon: return 1
        case .caballo, .alfil: return 3
        case .torre: return 5
        case .dama: return 9
        case .rey: return 100
        }
    }
}

extension Posicion {
    private static let saltos = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    private static let pasos = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]

    /// Las casillas con piezas de `bando` que atacan `casilla`, por geometría y en orden de casilla.
    /// Si en la casilla hay una pieza del mismo bando, el resultado son sus defensores.
    func atacantes(de casilla: Casilla, por bando: Bando) -> [Casilla] {
        let x = casilla.columna, y = casilla.fila
        var lista: [Casilla] = []

        func dentro(_ nx: Int, _ ny: Int) -> Bool { (0..<8).contains(nx) && (0..<8).contains(ny) }
        func hay(_ nx: Int, _ ny: Int, _ tipo: Tipo) -> Bool {
            dentro(nx, ny) && self[Casilla(columna: nx, fila: ny)] == Pieza(bando: bando, tipo: tipo)
        }

        // Un peón ataca en diagonal hacia adelante: el que ataca esta casilla está una fila más atrás.
        for dx in [-1, 1] where hay(x + dx, y - bando.avance, .peon) {
            lista.append(Casilla(columna: x + dx, fila: y - bando.avance))
        }
        for (dx, dy) in Self.saltos where hay(x + dx, y + dy, .caballo) {
            lista.append(Casilla(columna: x + dx, fila: y + dy))
        }
        for (dx, dy) in Self.pasos where hay(x + dx, y + dy, .rey) {
            lista.append(Casilla(columna: x + dx, fila: y + dy))
        }
        let lineas: [([(Int, Int)], Tipo)] = [
            ([(1, 0), (0, 1), (-1, 0), (0, -1)], .torre),
            ([(1, 1), (-1, 1), (-1, -1), (1, -1)], .alfil),
        ]
        for (direcciones, tipo) in lineas {
            for (dx, dy) in direcciones {
                var nx = x + dx, ny = y + dy
                while dentro(nx, ny) {
                    let c = Casilla(columna: nx, fila: ny)
                    if let p = self[c] {
                        if p.bando == bando && (p.tipo == tipo || p.tipo == .dama) { lista.append(c) }
                        break
                    }
                    nx += dx
                    ny += dy
                }
            }
        }
        return lista.sorted()
    }

    /// Las piezas de `bando` (menos el rey) que el rival puede capturar ganando material:
    /// las ataca alguien y, o nadie las defiende, o el atacante más barato vale menos que ellas.
    func colgadas(de bando: Bando) -> [Casilla] {
        var lista: [Casilla] = []
        for i in 0..<64 {
            let c = Casilla(i)
            guard let pieza = self[c], pieza.bando == bando, pieza.tipo != .rey else { continue }
            let rivales = atacantes(de: c, por: bando.rival)
            guard !rivales.isEmpty else { continue }
            if atacantes(de: c, por: bando).isEmpty { lista.append(c); continue }
            let masBarato = rivales.compactMap { self[$0]?.tipo.valor }.min() ?? 0
            if masBarato < pieza.tipo.valor { lista.append(c) }
        }
        return lista
    }

    /// La suma de valores de las piezas de `bando`, sin el rey.
    func material(de bando: Bando) -> Int {
        var suma = 0
        for i in 0..<64 {
            if let p = self[Casilla(i)], p.bando == bando, p.tipo != .rey { suma += p.tipo.valor }
        }
        return suma
    }
}
