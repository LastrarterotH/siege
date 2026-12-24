import Foundation

/// Una pieza sobre la mesa con identidad propia: así la interfaz sabe que la torre que estaba en a1 es la misma
/// que ahora está en d1, y la desliza en vez de borrarla y dibujar otra.
struct Ficha: Identifiable, Equatable {
    let id: Int
    var pieza: Pieza
    var casilla: Casilla
}

extension Ficha {
    /// Lleva las fichas a donde las deja una jugada hecha desde la posición `antes`: saca la capturada, mueve la torre
    /// del enroque y cambia el peón que corona. Las demás no se tocan.
    static func mover(_ fichas: inout [Ficha], _ j: Jugada, antes: Posicion) {
        guard let pieza = antes[j.desde] else { return }
        // La pieza capturada: la que estaba en la casilla de llegada o, al paso, el peón de al lado.
        var capturada: Casilla? = antes[j.hasta] != nil ? j.hasta : nil
        if pieza.tipo == .peon, j.desde.columna != j.hasta.columna, antes[j.hasta] == nil {
            capturada = Casilla(columna: j.hasta.columna, fila: j.desde.fila)
        }
        if let capturada { fichas.removeAll { $0.casilla == capturada } }
        if let i = fichas.firstIndex(where: { $0.casilla == j.desde }) {
            fichas[i].casilla = j.hasta
            if let corona = j.corona { fichas[i].pieza.tipo = corona }
        }
        if pieza.tipo == .rey, abs(j.hasta.columna - j.desde.columna) == 2 {
            let fila = j.desde.fila
            let (torreDesde, torreHasta) = j.hasta.columna == 6 ? (7, 5) : (0, 3)
            if let i = fichas.firstIndex(where: { $0.casilla == Casilla(columna: torreDesde, fila: fila) }) {
                fichas[i].casilla = Casilla(columna: torreHasta, fila: fila)
            }
        }
    }

    /// Las fichas de cada posición de una partida, de la primera a la última: una lista más que las jugadas.
    /// Cada pieza conserva su identidad de principio a fin: así el repaso la desliza de una jugada a otra,
    /// hacia adelante o hacia atrás, en vez de borrarla y dibujar otra.
    static func recorrido(de partida: Partida) -> [[Ficha]] {
        var fichas: [Ficha] = []
        for i in 0..<64 {
            if let pieza = partida.inicial[Casilla(i)] { fichas.append(Ficha(id: fichas.count, pieza: pieza, casilla: Casilla(i))) }
        }
        var todas = [fichas]
        for (i, j) in partida.jugadas.enumerated() where i < partida.posiciones.count {
            mover(&fichas, j, antes: partida.posiciones[i])
            todas.append(fichas)
        }
        return todas
    }
}

/// La mesa de juego: la partida, de qué lado juega la persona, qué pieza tiene elegida y las fichas a la vista.
/// Aquí vive toda la mecánica de tocar, arrastrar, coronar y deshacer, sin interfaz: se prueba sola.
struct Mesa: Equatable {
    private(set) var partida: Partida
    /// El bando de la persona. El otro lo juega el motor.
    private(set) var humano: Bando
    private(set) var fichas: [Ficha] = []
    /// La casilla de la pieza elegida.
    private(set) var seleccion: Casilla?
    /// Un peón llegó al final y falta elegir en qué se convierte.
    private(set) var coronacion: Coronacion?
    private var siguienteID = 0
    /// Si la pieza tocada ya estaba elegida antes de apretar: soltarla en su misma casilla la suelta.
    private var yaElegida = false

    struct Coronacion: Equatable {
        let desde: Casilla
        let hasta: Casilla
    }

    init(partida: Partida = Partida(), humano: Bando = .blancas) {
        self.partida = partida
        self.humano = humano
        rehacerFichas()
    }

    /// Si le toca mover a la persona.
    var turnoHumano: Bool { partida.enCurso && partida.actual.turno == humano }
    /// Si le toca mover al motor.
    var turnoMotor: Bool { partida.enCurso && partida.actual.turno != humano }

    /// A dónde puede ir la pieza elegida.
    var destinos: [Casilla] {
        guard let s = seleccion else { return [] }
        var vistos = Set<Casilla>()
        return partida.jugables.filter { $0.desde == s }.map(\.hasta).filter { vistos.insert($0).inserted }
    }

    // MARK: Tocar y arrastrar

    /// La persona aprieta una casilla. Devuelve la jugada si con eso movió.
    /// Con una pieza elegida, apretar uno de sus destinos la mueve; apretar otra pieza propia la elige;
    /// apretar cualquier otra cosa suelta la elección.
    @discardableResult
    mutating func apretar(_ c: Casilla) -> Jugada? {
        guard turnoHumano, coronacion == nil else { return nil }
        if let s = seleccion, s != c, destinos.contains(c) {
            return intentar(desde: s, hasta: c)
        }
        if let p = partida.actual[c], p.bando == humano {
            yaElegida = seleccion == c
            seleccion = c
        } else {
            seleccion = nil
            yaElegida = false
        }
        return nil
    }

    /// La persona suelta el botón sobre una casilla (o fuera del tablero, con nil). Devuelve la jugada si movió.
    /// Soltar sobre un destino mueve la pieza arrastrada; soltar sobre su propia casilla la deja elegida la primera vez
    /// y la suelta la segunda; soltar en cualquier otra parte la devuelve a su lugar, todavía elegida.
    @discardableResult
    mutating func soltar(en c: Casilla?) -> Jugada? {
        guard turnoHumano, coronacion == nil, let s = seleccion else { return nil }
        guard let c else { return nil }
        if c == s {
            if yaElegida { seleccion = nil }
            yaElegida = false
            return nil
        }
        if destinos.contains(c) { return intentar(desde: s, hasta: c) }
        return nil
    }

    private mutating func intentar(desde: Casilla, hasta: Casilla) -> Jugada? {
        let posibles = partida.jugables.filter { $0.desde == desde && $0.hasta == hasta }
        guard let primera = posibles.first else { return nil }
        if primera.corona != nil {
            // Hay que elegir la pieza: la jugada queda pendiente.
            coronacion = Coronacion(desde: desde, hasta: hasta)
            return nil
        }
        return hacer(primera) ? primera : nil
    }

    /// La persona elige en qué se convierte el peón que coronó.
    @discardableResult
    mutating func coronar(_ tipo: Tipo) -> Jugada? {
        guard let c = coronacion else { return nil }
        let j = Jugada(desde: c.desde, hasta: c.hasta, corona: tipo)
        coronacion = nil
        return hacer(j) ? j : nil
    }

    /// La persona se arrepiente de coronar: el peón vuelve y sigue elegido.
    mutating func cancelarCoronacion() { coronacion = nil }

    // MARK: Jugadas

    /// El motor juega. Devuelve si la jugada era legal y le tocaba.
    @discardableResult
    mutating func jugarMotor(_ j: Jugada) -> Bool {
        guard turnoMotor else { return false }
        return hacer(j)
    }

    private mutating func hacer(_ j: Jugada) -> Bool {
        let antes = partida.actual
        guard partida.jugar(j) else { return false }
        moverFichas(j, antes: antes)
        seleccion = nil
        yaElegida = false
        coronacion = nil
        return true
    }

    /// A ese bando se le acabó el tiempo: la partida termina y se suelta lo que estuviera a medio elegir.
    mutating func caerBandera(_ b: Bando) {
        guard partida.enCurso else { return }
        partida.caerBandera(b)
        seleccion = nil
        yaElegida = false
        coronacion = nil
    }

    /// Si hay una jugada de la persona que deshacer.
    var puedeDeshacer: Bool {
        var turno = partida.inicial.turno
        for _ in partida.jugadas {
            if turno == humano { return true }
            turno = turno.rival
        }
        return false
    }

    /// Vuelve atrás hasta antes de la última jugada de la persona: quita esa jugada y, si la hubo, la respuesta del motor.
    @discardableResult
    mutating func deshacer() -> Bool {
        guard puedeDeshacer else { return false }
        while partida.deshacer() != nil {
            // Tras quitar una jugada, le toca a quien la había hecho.
            if partida.actual.turno == humano { break }
        }
        limpiar()
        return true
    }

    /// Empieza una partida nueva con el mismo bando.
    mutating func nueva(desde inicial: Posicion = .inicial) {
        partida = Partida(desde: inicial)
        fichas = []
        limpiar()
    }

    /// La persona pasa a jugar con el otro bando, desde la posición en que está la partida.
    mutating func cambiarLado() {
        humano = humano.rival
        seleccion = nil
        yaElegida = false
        coronacion = nil
    }

    private mutating func limpiar() {
        seleccion = nil
        yaElegida = false
        coronacion = nil
        rehacerFichas()
    }

    // MARK: Fichas

    /// Arma las fichas según la posición. Una ficha que sigue con la misma pieza en la misma casilla conserva su identidad.
    private mutating func rehacerFichas() {
        let p = partida.actual
        var nuevas: [Ficha] = []
        for i in 0..<64 {
            let c = Casilla(i)
            guard let pieza = p[c] else { continue }
            if let vieja = fichas.first(where: { $0.casilla == c && $0.pieza == pieza }) {
                nuevas.append(vieja)
            } else {
                nuevas.append(Ficha(id: siguienteID, pieza: pieza, casilla: c))
                siguienteID += 1
            }
        }
        fichas = nuevas
    }

    private mutating func moverFichas(_ j: Jugada, antes: Posicion) {
        Ficha.mover(&fichas, j, antes: antes)
    }
}
