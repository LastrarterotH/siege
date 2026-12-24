import Foundation

// Las reglas del ajedrez: tablero, jugadas legales, jaque, enroque, captura al paso y coronación.
// No depende de la interfaz ni del motor: lo compilan también las pruebas y las herramientas.

/// Los dos bandos.
enum Bando: Int, CaseIterable, Codable {
    case blancas = 0, negras = 1

    var rival: Bando { self == .blancas ? .negras : .blancas }
    /// Hacia dónde avanzan sus peones: las blancas suben de fila, las negras bajan.
    var avance: Int { self == .blancas ? 1 : -1 }
}

enum Tipo: Int, CaseIterable {
    case peon, caballo, alfil, torre, dama, rey

    /// Letra en FEN y en el protocolo del motor (inglés, en minúscula).
    var letra: Character { ["p", "n", "b", "r", "q", "k"][rawValue] }

    init?(letra: Character) {
        switch letra {
        case "p": self = .peon
        case "n": self = .caballo
        case "b": self = .alfil
        case "r": self = .torre
        case "q": self = .dama
        case "k": self = .rey
        default: return nil
        }
    }
}

struct Pieza: Hashable {
    var bando: Bando
    var tipo: Tipo
}

/// Una casilla del tablero: 0 es a1, 7 es h1 y 63 es h8.
struct Casilla: Hashable, Comparable {
    let indice: Int

    init(_ indice: Int) { self.indice = indice }
    init(columna: Int, fila: Int) { indice = fila * 8 + columna }

    /// Desde su nombre, como "e4".
    init?(_ nombre: String) {
        let c = Array(nombre.unicodeScalars)
        guard c.count == 2 else { return nil }
        let columna = Int(c[0].value) - 97, fila = Int(c[1].value) - 49
        guard (0..<8).contains(columna), (0..<8).contains(fila) else { return nil }
        self.init(columna: columna, fila: fila)
    }

    var columna: Int { indice & 7 }
    var fila: Int { indice >> 3 }
    var letraColumna: String { String(UnicodeScalar(UInt8(97 + columna))) }
    var nombre: String { letraColumna + String(fila + 1) }
    /// a1 es oscura.
    var esClara: Bool { (columna + fila) % 2 == 1 }

    static func < (a: Casilla, b: Casilla) -> Bool { a.indice < b.indice }
}

/// Una jugada: de dónde sale la pieza, a dónde llega y, si un peón corona, en qué se convierte.
/// El enroque se anota como la jugada del rey (e1 a g1, e1 a c1).
struct Jugada: Hashable {
    let desde: Casilla
    let hasta: Casilla
    var corona: Tipo? = nil

    init(desde: Casilla, hasta: Casilla, corona: Tipo? = nil) {
        self.desde = desde
        self.hasta = hasta
        self.corona = corona
    }

    /// Desde el texto del protocolo del motor, como "e2e4" o "e7e8q".
    init?(uci: String) {
        let t = Array(uci)
        guard t.count == 4 || t.count == 5,
              let desde = Casilla(String(t[0...1])), let hasta = Casilla(String(t[2...3])) else { return nil }
        var corona: Tipo? = nil
        if t.count == 5 {
            guard let tipo = Tipo(letra: t[4]), tipo != .peon, tipo != .rey else { return nil }
            corona = tipo
        }
        self.init(desde: desde, hasta: hasta, corona: corona)
    }

    var uci: String { desde.nombre + hasta.nombre + (corona.map { String($0.letra) } ?? "") }
}

/// Qué enroques siguen permitidos.
struct Enroques: OptionSet, Hashable {
    let rawValue: Int
    static let blancoCorto = Enroques(rawValue: 1)
    static let blancoLargo = Enroques(rawValue: 2)
    static let negroCorto = Enroques(rawValue: 4)
    static let negroLargo = Enroques(rawValue: 8)
    static let todos: Enroques = [.blancoCorto, .blancoLargo, .negroCorto, .negroLargo]

    static func corto(_ b: Bando) -> Enroques { b == .blancas ? .blancoCorto : .negroCorto }
    static func largo(_ b: Bando) -> Enroques { b == .blancas ? .blancoLargo : .negroLargo }
}

/// Una posición completa: lo que hay en el tablero y todo lo que hace falta para saber qué se puede jugar.
struct Posicion: Equatable {
    private(set) var casillas: [Pieza?]
    private(set) var turno: Bando
    private(set) var enroques: Enroques
    /// La casilla donde se puede capturar al paso. Solo está si de verdad hay una captura legal.
    private(set) var alPaso: Casilla?
    /// Medias jugadas desde la última captura o el último avance de peón (para la regla de las 50 jugadas).
    private(set) var medias: Int
    /// Número de la jugada: parte en 1 y sube cada vez que juegan las negras.
    private(set) var numero: Int

    static let fenInicial = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    static let inicial = Posicion(fen: fenInicial)!

    subscript(c: Casilla) -> Pieza? { casillas[c.indice] }

    // MARK: FEN

    /// Lee una posición en notación FEN. Devuelve nil si el texto no describe una posición jugable.
    init?(fen: String) {
        let partes = fen.split(separator: " ").map(String.init)
        guard partes.count >= 4 else { return nil }
        let filas = partes[0].split(separator: "/", omittingEmptySubsequences: false)
        guard filas.count == 8 else { return nil }
        var tablero = [Pieza?](repeating: nil, count: 64)
        for (n, texto) in filas.enumerated() {
            let fila = 7 - n
            var columna = 0
            for ch in texto {
                if let salto = ch.wholeNumberValue {
                    guard (1...8).contains(salto) else { return nil }
                    columna += salto
                } else {
                    guard columna < 8, let minuscula = ch.lowercased().first, let tipo = Tipo(letra: minuscula) else { return nil }
                    tablero[fila * 8 + columna] = Pieza(bando: ch.isUppercase ? .blancas : .negras, tipo: tipo)
                    columna += 1
                }
            }
            guard columna == 8 else { return nil }
        }
        switch partes[1] {
        case "w": turno = .blancas
        case "b": turno = .negras
        default: return nil
        }
        var derechos: Enroques = []
        if partes[2] != "-" {
            for ch in partes[2] {
                switch ch {
                case "K": derechos.insert(.blancoCorto)
                case "Q": derechos.insert(.blancoLargo)
                case "k": derechos.insert(.negroCorto)
                case "q": derechos.insert(.negroLargo)
                default: return nil
                }
            }
        }
        var paso: Casilla? = nil
        if partes[3] != "-" {
            guard let c = Casilla(partes[3]) else { return nil }
            paso = c
        }
        casillas = tablero
        enroques = derechos
        alPaso = paso
        medias = partes.count > 4 ? max(0, Int(partes[4]) ?? 0) : 0
        numero = partes.count > 5 ? max(1, Int(partes[5]) ?? 1) : 1

        // Un rey por bando, ningún peón en la primera ni en la última fila, y el que no mueve no puede estar en jaque.
        for b in Bando.allCases {
            guard tablero.filter({ $0 == Pieza(bando: b, tipo: .rey) }).count == 1 else { return nil }
        }
        for i in Array(0..<8) + Array(56..<64) where tablero[i]?.tipo == .peon { return nil }
        guard let reyRival = rey(de: turno.rival), !atacada(reyRival, por: turno) else { return nil }

        // Un derecho de enroque sin su rey o su torre en casa no vale.
        for b in Bando.allCases {
            let fila = b == .blancas ? 0 : 7
            let reyEnCasa = tablero[fila * 8 + 4] == Pieza(bando: b, tipo: .rey)
            let torre = Pieza(bando: b, tipo: .torre)
            if !reyEnCasa || tablero[fila * 8 + 7] != torre { enroques.remove(Enroques.corto(b)) }
            if !reyEnCasa || tablero[fila * 8] != torre { enroques.remove(Enroques.largo(b)) }
        }
        depurarAlPaso()
    }

    /// La posición en notación FEN.
    var fen: String { clave + " \(medias) \(numero)" }

    /// Lo que distingue una posición de otra para la regla de la repetición: piezas, turno, enroques y captura al paso.
    var clave: String {
        var texto = ""
        for fila in stride(from: 7, through: 0, by: -1) {
            var vacias = 0
            for columna in 0..<8 {
                if let p = casillas[fila * 8 + columna] {
                    if vacias > 0 { texto += String(vacias); vacias = 0 }
                    let letra = String(p.tipo.letra)
                    texto += p.bando == .blancas ? letra.uppercased() : letra
                } else {
                    vacias += 1
                }
            }
            if vacias > 0 { texto += String(vacias) }
            if fila > 0 { texto += "/" }
        }
        texto += turno == .blancas ? " w " : " b "
        var derechos = ""
        if enroques.contains(.blancoCorto) { derechos += "K" }
        if enroques.contains(.blancoLargo) { derechos += "Q" }
        if enroques.contains(.negroCorto) { derechos += "k" }
        if enroques.contains(.negroLargo) { derechos += "q" }
        texto += derechos.isEmpty ? "-" : derechos
        texto += " " + (alPaso?.nombre ?? "-")
        return texto
    }

    // MARK: Ataques

    private static let saltosCaballo = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    private static let pasosRey = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    private static let rectas = [(1, 0), (0, 1), (-1, 0), (0, -1)]
    private static let diagonales = [(1, 1), (-1, 1), (-1, -1), (1, -1)]

    /// Dónde está el rey de un bando.
    func rey(de b: Bando) -> Casilla? {
        let buscado = Pieza(bando: b, tipo: .rey)
        return casillas.firstIndex(of: buscado).map { Casilla($0) }
    }

    /// Si alguna pieza del bando `b` ataca la casilla.
    func atacada(_ c: Casilla, por b: Bando) -> Bool {
        let x = c.columna, y = c.fila
        // Un peón ataca en diagonal hacia adelante: el que ataca esta casilla está una fila más atrás.
        let filaPeon = y - b.avance
        if (0..<8).contains(filaPeon) {
            for dx in [-1, 1] where (0..<8).contains(x + dx) {
                if casillas[filaPeon * 8 + x + dx] == Pieza(bando: b, tipo: .peon) { return true }
            }
        }
        for (dx, dy) in Self.saltosCaballo {
            let nx = x + dx, ny = y + dy
            if (0..<8).contains(nx), (0..<8).contains(ny), casillas[ny * 8 + nx] == Pieza(bando: b, tipo: .caballo) { return true }
        }
        for (dx, dy) in Self.pasosRey {
            let nx = x + dx, ny = y + dy
            if (0..<8).contains(nx), (0..<8).contains(ny), casillas[ny * 8 + nx] == Pieza(bando: b, tipo: .rey) { return true }
        }
        for (direcciones, tipo) in [(Self.rectas, Tipo.torre), (Self.diagonales, Tipo.alfil)] {
            for (dx, dy) in direcciones {
                var nx = x + dx, ny = y + dy
                while (0..<8).contains(nx), (0..<8).contains(ny) {
                    if let p = casillas[ny * 8 + nx] {
                        if p.bando == b && (p.tipo == tipo || p.tipo == .dama) { return true }
                        break
                    }
                    nx += dx
                    ny += dy
                }
            }
        }
        return false
    }

    /// Si el rey del bando que mueve está en jaque.
    var enJaque: Bool {
        guard let r = rey(de: turno) else { return false }
        return atacada(r, por: turno.rival)
    }

    // MARK: Jugadas

    /// Las jugadas que siguen el movimiento de cada pieza, sin revisar todavía si dejan al rey propio en jaque.
    private func seudolegales() -> [Jugada] {
        var lista: [Jugada] = []
        lista.reserveCapacity(48)
        let yo = turno
        for i in 0..<64 {
            guard let p = casillas[i], p.bando == yo else { continue }
            let c = Casilla(i)
            let x = c.columna, y = c.fila
            switch p.tipo {
            case .peon:
                let ny = y + yo.avance
                guard (0..<8).contains(ny) else { continue }
                let filaCorona = yo == .blancas ? 7 : 0
                let filaSalida = yo == .blancas ? 1 : 6
                func avanzar(a h: Casilla) {
                    if h.fila == filaCorona {
                        for t in [Tipo.dama, .torre, .alfil, .caballo] { lista.append(Jugada(desde: c, hasta: h, corona: t)) }
                    } else {
                        lista.append(Jugada(desde: c, hasta: h))
                    }
                }
                if casillas[ny * 8 + x] == nil {
                    avanzar(a: Casilla(columna: x, fila: ny))
                    let doble = y + 2 * yo.avance
                    if y == filaSalida, casillas[doble * 8 + x] == nil {
                        lista.append(Jugada(desde: c, hasta: Casilla(columna: x, fila: doble)))
                    }
                }
                for dx in [-1, 1] where (0..<8).contains(x + dx) {
                    let h = Casilla(columna: x + dx, fila: ny)
                    if let q = casillas[h.indice] {
                        if q.bando != yo { avanzar(a: h) }
                    } else if h == alPaso {
                        lista.append(Jugada(desde: c, hasta: h))
                    }
                }
            case .caballo:
                for (dx, dy) in Self.saltosCaballo {
                    let nx = x + dx, ny = y + dy
                    guard (0..<8).contains(nx), (0..<8).contains(ny) else { continue }
                    if casillas[ny * 8 + nx]?.bando != yo { lista.append(Jugada(desde: c, hasta: Casilla(columna: nx, fila: ny))) }
                }
            case .rey:
                for (dx, dy) in Self.pasosRey {
                    let nx = x + dx, ny = y + dy
                    guard (0..<8).contains(nx), (0..<8).contains(ny) else { continue }
                    if casillas[ny * 8 + nx]?.bando != yo { lista.append(Jugada(desde: c, hasta: Casilla(columna: nx, fila: ny))) }
                }
                // Enroque: rey y torre en casa y sin haberse movido, el camino libre, y el rey no parte, no pasa
                // ni llega por una casilla atacada.
                let casa = yo == .blancas ? 0 : 7
                guard x == 4, y == casa else { continue }
                let torre = Pieza(bando: yo, tipo: .torre)
                func libre(_ columna: Int) -> Bool { casillas[casa * 8 + columna] == nil }
                func segura(_ columna: Int) -> Bool { !atacada(Casilla(columna: columna, fila: casa), por: yo.rival) }
                if enroques.contains(Enroques.corto(yo)), casillas[casa * 8 + 7] == torre,
                   libre(5), libre(6), segura(4), segura(5), segura(6) {
                    lista.append(Jugada(desde: c, hasta: Casilla(columna: 6, fila: casa)))
                }
                if enroques.contains(Enroques.largo(yo)), casillas[casa * 8] == torre,
                   libre(1), libre(2), libre(3), segura(4), segura(3), segura(2) {
                    lista.append(Jugada(desde: c, hasta: Casilla(columna: 2, fila: casa)))
                }
            case .alfil, .torre, .dama:
                var direcciones: [(Int, Int)] = []
                if p.tipo != .alfil { direcciones += Self.rectas }
                if p.tipo != .torre { direcciones += Self.diagonales }
                for (dx, dy) in direcciones {
                    var nx = x + dx, ny = y + dy
                    while (0..<8).contains(nx), (0..<8).contains(ny) {
                        if let q = casillas[ny * 8 + nx] {
                            if q.bando != yo { lista.append(Jugada(desde: c, hasta: Casilla(columna: nx, fila: ny))) }
                            break
                        }
                        lista.append(Jugada(desde: c, hasta: Casilla(columna: nx, fila: ny)))
                        nx += dx
                        ny += dy
                    }
                }
            }
        }
        return lista
    }

    /// Todas las jugadas legales del bando que mueve.
    func legales() -> [Jugada] {
        let yo = turno
        let reyAhora = rey(de: yo)
        return seudolegales().filter { j in
            let despues = moverSinDepurar(j)
            let r = casillas[j.desde.indice]?.tipo == .rey ? j.hasta : reyAhora
            guard let r else { return false }
            return !despues.atacada(r, por: yo.rival)
        }
    }

    /// La posición que queda después de una jugada. No revisa que la jugada sea legal: eso lo hace quien la elige.
    func mover(_ j: Jugada) -> Posicion {
        var despues = moverSinDepurar(j)
        despues.depurarAlPaso()
        return despues
    }

    private func moverSinDepurar(_ j: Jugada) -> Posicion {
        guard let pieza = casillas[j.desde.indice] else { return self }
        var p = self
        var captura = casillas[j.hasta.indice] != nil
        p.alPaso = nil

        // Captura al paso: un peón que va en diagonal a una casilla vacía se lleva al peón que quedó a su lado.
        if pieza.tipo == .peon, j.desde.columna != j.hasta.columna, casillas[j.hasta.indice] == nil {
            p.casillas[Casilla(columna: j.hasta.columna, fila: j.desde.fila).indice] = nil
            captura = true
        }
        // Enroque: el rey se mueve dos columnas y la torre salta a su otro lado.
        if pieza.tipo == .rey, abs(j.hasta.columna - j.desde.columna) == 2 {
            let fila = j.desde.fila
            let (torreDesde, torreHasta) = j.hasta.columna == 6 ? (7, 5) : (0, 3)
            p.casillas[fila * 8 + torreHasta] = p.casillas[fila * 8 + torreDesde]
            p.casillas[fila * 8 + torreDesde] = nil
        }
        p.casillas[j.hasta.indice] = j.corona.map { Pieza(bando: pieza.bando, tipo: $0) } ?? pieza
        p.casillas[j.desde.indice] = nil

        if pieza.tipo == .peon, abs(j.hasta.fila - j.desde.fila) == 2 {
            p.alPaso = Casilla(columna: j.desde.columna, fila: (j.desde.fila + j.hasta.fila) / 2)
        }
        // Mover el rey o una torre, o capturar una torre en su casa, quita el derecho a ese enroque.
        for c in [j.desde, j.hasta] {
            switch c.indice {
            case 0: p.enroques.remove(.blancoLargo)
            case 7: p.enroques.remove(.blancoCorto)
            case 4: p.enroques.subtract([.blancoCorto, .blancoLargo])
            case 56: p.enroques.remove(.negroLargo)
            case 63: p.enroques.remove(.negroCorto)
            case 60: p.enroques.subtract([.negroCorto, .negroLargo])
            default: break
            }
        }
        p.medias = (pieza.tipo == .peon || captura) ? 0 : medias + 1
        if turno == .negras { p.numero += 1 }
        p.turno = turno.rival
        return p
    }

    /// Deja la casilla de captura al paso solo si el bando que mueve tiene de verdad una captura legal ahí.
    /// Así dos posiciones se consideran iguales cuando permiten exactamente las mismas jugadas.
    private mutating func depurarAlPaso() {
        guard let paso = alPaso else { return }
        let yo = turno
        // El peón que avanzó dos casillas está justo "detrás" de la casilla de paso, visto desde quien captura.
        let filaPeon = paso.fila - yo.avance
        let filaEsperada = yo == .blancas ? 5 : 2
        guard paso.fila == filaEsperada, casillas[paso.indice] == nil,
              casillas[filaPeon * 8 + paso.columna] == Pieza(bando: yo.rival, tipo: .peon) else {
            alPaso = nil
            return
        }
        var hayCaptura = false
        for dx in [-1, 1] where (0..<8).contains(paso.columna + dx) {
            let c = Casilla(columna: paso.columna + dx, fila: filaPeon)
            guard casillas[c.indice] == Pieza(bando: yo, tipo: .peon) else { continue }
            let despues = moverSinDepurar(Jugada(desde: c, hasta: paso))
            if let r = despues.rey(de: yo), !despues.atacada(r, por: yo.rival) { hayCaptura = true }
        }
        if !hayCaptura { alPaso = nil }
    }

    // MARK: Finales sin jugadas

    /// Si no queda material con el que alguien pueda dar mate: rey contra rey, rey y una pieza menor contra rey,
    /// o solo alfiles que corren todos por casillas del mismo color.
    var materialInsuficiente: Bool {
        var caballos = 0
        var coloresDeAlfil = Set<Bool>()
        for (i, pieza) in casillas.enumerated() {
            guard let pieza else { continue }
            switch pieza.tipo {
            case .rey: continue
            case .peon, .torre, .dama: return false
            case .caballo: caballos += 1
            case .alfil: coloresDeAlfil.insert(Casilla(i).esClara)
            }
        }
        if caballos == 0 { return coloresDeAlfil.count <= 1 }
        return caballos == 1 && coloresDeAlfil.isEmpty
    }

    /// Cuántas posiciones distintas se alcanzan en `profundidad` medias jugadas. Sirve para comprobar las reglas
    /// contra cifras conocidas.
    func contar(profundidad: Int) -> Int {
        if profundidad <= 0 { return 1 }
        let jugadas = legales()
        if profundidad == 1 { return jugadas.count }
        var total = 0
        for j in jugadas { total += mover(j).contar(profundidad: profundidad - 1) }
        return total
    }
}

// MARK: Notación

extension Tipo {
    /// Inicial en la notación en español: Rey, Dama, Torre, Alfil, Caballo. El peón no lleva letra.
    var inicial: String { ["", "C", "A", "T", "D", "R"][rawValue] }
    var nombre: String { ["peón", "caballo", "alfil", "torre", "dama", "rey"][rawValue] }
}

extension Posicion {
    /// La misma posición si quien mueve pasara su turno. No es una jugada del ajedrez: sirve para ver qué amenaza
    /// quien acaba de jugar, es decir, qué haría si le tocara otra vez. Solo vale si nadie está en jaque.
    func pasando() -> Posicion {
        var p = self
        p.turno = turno.rival
        p.alPaso = nil
        return p
    }

    /// La jugada en notación algebraica con las iniciales en español, como "Cf3", "exd5", "O-O" o "e8=D+".
    func notacion(_ j: Jugada) -> String {
        guard let pieza = self[j.desde] else { return j.uci }
        let despues = mover(j)
        var sufijo = ""
        if despues.enJaque { sufijo = despues.legales().isEmpty ? "#" : "+" }

        if pieza.tipo == .rey, abs(j.hasta.columna - j.desde.columna) == 2 {
            return (j.hasta.columna == 6 ? "O-O" : "O-O-O") + sufijo
        }
        let captura = self[j.hasta] != nil || (pieza.tipo == .peon && j.desde.columna != j.hasta.columna)
        var texto = pieza.tipo.inicial
        if pieza.tipo == .peon {
            if captura { texto += j.desde.letraColumna }
        } else {
            // Si otra pieza igual puede llegar a la misma casilla, se aclara cuál: por columna, por fila o por las dos.
            let otras = legales().filter { $0.hasta == j.hasta && $0.desde != j.desde && self[$0.desde] == pieza }
            if !otras.isEmpty {
                if !otras.contains(where: { $0.desde.columna == j.desde.columna }) {
                    texto += j.desde.letraColumna
                } else if !otras.contains(where: { $0.desde.fila == j.desde.fila }) {
                    texto += String(j.desde.fila + 1)
                } else {
                    texto += j.desde.nombre
                }
            }
        }
        if captura { texto += "x" }
        texto += j.hasta.nombre
        if let corona = j.corona { texto += "=" + corona.inicial }
        return texto + sufijo
    }
}
