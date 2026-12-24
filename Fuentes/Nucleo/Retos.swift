import Foundation

// Los retos: tres por rival, pensados para lo que ese rival enseña. Cada uno da una estrella la primera vez que
// se logra, se gane o se pierda la partida. Todo sale de las jugadas: si se deshace una, lo logrado con ella se va.

/// Cómo va un reto en la partida.
enum EstadoReto: Equatable { case pendiente, logrado, fallado }

/// Lo que hay que hacer. Las "jugadas" son las de la persona: "en 8 jugadas" es en sus primeras ocho.
enum Regla: Equatable {
    /// La primera jugada lleva dos casillas adelante el peón de d o el de e.
    case abrirAlCentro
    case jaque
    /// Sacar de su casilla de partida tantos caballos y alfiles, y enrocar si se pide; con plazo o sin él.
    case sacar(caballos: Int, alfiles: Int, enroque: Bool, en: Int?)
    case capturarCon(Tipo)
    /// Capturar una pieza a la que nadie defendía.
    case capturarSinDefensa
    case capturar(Tipo)
    /// Dar jaque con una pieza de ese tipo: es ella la que ataca al rey.
    case jaqueCon(Tipo)
    /// Que no capturen la dama propia. Con `ganando`, además hay que ganar.
    case cuidarDama(ganando: Bool)
    /// Que no capturen ninguna pieza propia que estuviera sin defensa. Los peones no cuentan.
    case sinRegalar
    /// Tener una torre en una columna sin peones.
    case torreEnColumnaAbierta
    /// No mover la dama en las primeras jugadas.
    case damaEnCasa(jugadas: Int)
    /// Recibir menos jaques que el tope en toda la partida.
    case pocosJaques(menosDe: Int)
    case coronar
    /// Enrocar y ganar.
    case ganarEnrocado
    case ganarSinDeshacer
    case ganar
}

/// Un reto de un rival.
struct Reto: Equatable, Identifiable {
    /// Con esto se guarda la estrella: no cambia aunque cambie el texto.
    let id: String
    /// El nivel del rival al que pertenece.
    let nivel: Int
    /// Lo que lee quien juega.
    let texto: String
    /// Por qué conviene: lo dice el personaje cuando se toca el reto.
    let pista: String
    let regla: Regla
}

enum Retos {
    /// Los puntos que da una estrella la primera vez que se logra.
    static let puntosPorEstrella = 40
    /// Cuántas jugadas propias tiene que durar una partida perdida para que cuenten los retos de cuidar algo
    /// (no perder la dama, no regalar piezas, recibir pocos jaques): perder enseguida no es haber cuidado nada.
    static let jugadasParaCuidar = 10

    /// Los tres retos del rival de ese nivel.
    static func de(nivel: Int) -> [Reto] { todos.filter { $0.nivel == nivel } }

    static func reto(_ id: String) -> Reto? { todos.first { $0.id == id } }

    private static func reto(_ nivel: Int, _ clave: String, _ texto: String, _ regla: Regla, pista: String) -> Reto {
        Reto(id: "\(nivel)-\(clave)", nivel: nivel, texto: texto, pista: pista, regla: regla)
    }

    /// Tres por rival, en el orden de los niveles. Cada rival enseña una idea y sus retos la practican.
    static let todos: [Reto] = [
        // Pipo, el paje: cómo se empieza.
        reto(1, "centro", "Abre con un peón del centro", .abrirAlCentro,
             pista: "Los peones de d y e abren camino a mis piezas."),
        reto(1, "sacar", "Saca un caballo y un alfil", .sacar(caballos: 1, alfiles: 1, enroque: false, en: nil),
             pista: "Las piezas de atrás no ayudan hasta que salen."),
        reto(1, "jaque", "Dale jaque a Pipo", .jaque,
             pista: "Jaque es atacar al rey. Él tiene que salvarlo."),
        // Trasto, el bufón: se distrae y deja piezas solas.
        reto(2, "sola", "Captura una pieza sin defensa", .capturarSinDefensa,
             pista: "Si nadie la cuida, me la llevo gratis."),
        reto(2, "peon", "Da jaque con un peón", .jaqueCon(.peon),
             pista: "El peón da jaque en diagonal, igual que captura."),
        reto(2, "dama", "No pierdas tu dama", .cuidarDama(ganando: false),
             pista: "La dama es mi pieza más fuerte: la cuido."),
        // Brida, la jinete: los caballos.
        reto(3, "caballos", "Saca tus dos caballos en 8 jugadas", .sacar(caballos: 2, alfiles: 0, enroque: false, en: 8),
             pista: "Los caballos saltan mejor desde el centro."),
        reto(3, "captura", "Captura con un caballo", .capturarCon(.caballo),
             pista: "El caballo salta en L, por encima de todos."),
        reto(3, "jaque", "Da jaque con un caballo", .jaqueCon(.caballo),
             pista: "Del jaque de un caballo nadie se tapa."),
        // Fray Sesgo, el alfil: las diagonales y las piezas defendidas.
        reto(4, "alfiles", "Saca tus dos alfiles en 10 jugadas", .sacar(caballos: 0, alfiles: 2, enroque: false, en: 10),
             pista: "Un alfil necesita diagonales abiertas."),
        reto(4, "captura", "Captura con un alfil", .capturarCon(.alfil),
             pista: "El alfil ve lejos, siempre en diagonal."),
        reto(4, "regalar", "Termina sin regalar piezas", .sinRegalar,
             pista: "Antes de mover, miro quién cuida mi pieza."),
        // Doña Almena, la torre: el enroque y las torres.
        reto(5, "enroque", "Enroca en tus primeras 10 jugadas", .sacar(caballos: 0, alfiles: 0, enroque: true, en: 10),
             pista: "Enrocar guarda al rey detrás de sus peones."),
        reto(5, "columna", "Lleva una torre a una columna abierta", .torreEnColumnaAbierta,
             pista: "Sin peones en la columna, la torre corre libre."),
        reto(5, "captura", "Captura con una torre", .capturarCon(.torre),
             pista: "La torre va derecho, tan lejos como quiera."),
        // Dama Brava, la reina: la dama.
        reto(6, "paciencia", "No saques tu dama en 6 jugadas", .damaEnCasa(jugadas: 6),
             pista: "Si la dama sale temprano, la persiguen."),
        reto(6, "captura", "Captura su dama", .capturar(.dama),
             pista: "Sin su dama, ataca mucho menos."),
        reto(6, "ganar", "Gánale sin perder tu dama", .cuidarDama(ganando: true),
             pista: "Con mi dama en el tablero, ganar es más fácil."),
        // Rey Roque, el rey: el rey seguro.
        reto(7, "jaques", "Que te dé menos de 3 jaques", .pocosJaques(menosDe: 3),
             pista: "Un rey bien guardado casi no recibe jaques."),
        reto(7, "coronar", "Corona un peón", .coronar,
             pista: "Un peón que llega al final se vuelve dama."),
        reto(7, "enrocado", "Gánale con tu rey enrocado", .ganarEnrocado,
             pista: "Primero el rey a salvo. Después, el ataque."),
        // Maestro Paltosky, el jefe final: todo junto.
        reto(8, "apertura", "Saca 4 piezas y enroca en 12 jugadas", .sacar(caballos: 2, alfiles: 2, enroque: true, en: 12),
             pista: "Caballos y alfiles afuera, y el rey enrocado."),
        reto(8, "firme", "Gánale sin deshacer jugadas", .ganarSinDeshacer,
             pista: "Pienso antes de tocar: no hay vuelta atrás."),
        reto(8, "jefe", "Dale jaque mate al jefe final", .ganar,
             pista: "El último jaque mate del castillo."),
    ]
}

extension Reto {
    /// Cómo va este reto en la partida, visto desde quien juega. `deshizo` dice si se deshizo alguna jugada.
    func estado(en partida: Partida, humano: Bando, deshizo: Bool = false) -> EstadoReto {
        let visto = Recuento(partida, humano: humano)
        let gano = partida.final?.ganador == humano
        let termino = partida.final != nil
        /// Lo que se decide recién al final: mientras tanto queda pendiente.
        func alFinal(_ logrado: Bool) -> EstadoReto { termino ? (logrado ? .logrado : .fallado) : .pendiente }
        /// Lo que se logra en cualquier momento: si la partida terminó sin lograrlo, ya no se puede.
        func cuandoSea(_ logrado: Bool) -> EstadoReto { logrado ? .logrado : (termino ? .fallado : .pendiente) }
        /// Lo que se cuida durante toda la partida y se premia al terminar. Perder en pocas jugadas no es haber cuidado
        /// nada: una derrota solo cuenta si la partida duró lo suyo.
        let perdioPronto = partida.final?.ganador == humano.rival && visto.propias < Retos.jugadasParaCuidar
        func alCuidar(_ logrado: Bool) -> EstadoReto { alFinal(logrado && !perdioPronto) }

        switch regla {
        case .abrirAlCentro:
            guard let abrio = visto.abrioAlCentro else { return cuandoSea(false) }
            return abrio ? .logrado : .fallado
        case .jaque:
            return cuandoSea(visto.jaquesDados > 0)
        case .sacar(let caballos, let alfiles, let enroque, let plazo):
            let dentro = { (jugada: Int) in plazo.map { jugada <= $0 } ?? true }
            let listo = visto.caballosFuera.filter(dentro).count >= caballos
                && visto.alfilesFuera.filter(dentro).count >= alfiles
                && (!enroque || visto.enroque.map(dentro) == true)
            if listo { return .logrado }
            if let plazo, visto.propias >= plazo { return .fallado }
            return cuandoSea(false)
        case .capturarCon(let tipo):
            return cuandoSea(visto.capturoCon.contains(tipo))
        case .capturarSinDefensa:
            return cuandoSea(visto.capturoSinDefensa)
        case .capturar(let tipo):
            return cuandoSea(visto.capturo.contains(tipo))
        case .jaqueCon(let tipo):
            return cuandoSea(visto.jaqueCon.contains(tipo))
        case .cuidarDama(let ganando):
            if visto.perdioDama { return .fallado }
            return ganando ? alFinal(gano) : alCuidar(true)
        case .sinRegalar:
            return visto.regalo ? .fallado : alCuidar(true)
        case .torreEnColumnaAbierta:
            return cuandoSea(visto.torreEnColumnaAbierta)
        case .damaEnCasa(let jugadas):
            if let primera = visto.primeraDeDama, primera <= jugadas { return .fallado }
            if visto.propias >= jugadas { return .logrado }
            return alCuidar(true)
        case .pocosJaques(let tope):
            return visto.jaquesRecibidos >= tope ? .fallado : alCuidar(true)
        case .coronar:
            return cuandoSea(visto.corono)
        case .ganarEnrocado:
            // Sin enroque hecho y sin derecho a enrocar, ya no se puede.
            if visto.enroque == nil && !visto.puedeEnrocar { return .fallado }
            return alFinal(gano && visto.enroque != nil)
        case .ganarSinDeshacer:
            return deshizo ? .fallado : alFinal(gano)
        case .ganar:
            // Pide el jaque mate: ganar por tiempo no alcanza.
            return alFinal(partida.final == .mate(ganador: humano))
        }
    }
}

/// Lo que pasó en una partida, contado una sola vez para decidir cualquier reto.
private struct Recuento {
    /// Cuántas jugadas lleva la persona.
    var propias = 0
    /// Si su primera jugada llevó dos casillas adelante el peón de d o el de e. Nil si todavía no juega.
    var abrioAlCentro: Bool?
    var jaquesDados = 0
    var jaquesRecibidos = 0
    /// En qué jugada propia salió cada caballo y cada alfil de su casilla de partida.
    var caballosFuera: [Int] = []
    var alfilesFuera: [Int] = []
    /// En qué jugada propia enrocó.
    var enroque: Int?
    /// Todavía tiene derecho a enrocar de algún lado.
    var puedeEnrocar = true
    /// Con qué piezas capturó y qué piezas capturó.
    var capturoCon = Set<Tipo>()
    var capturo = Set<Tipo>()
    var capturoSinDefensa = false
    /// Con qué piezas dio jaque.
    var jaqueCon = Set<Tipo>()
    var perdioDama = false
    /// Le capturaron una pieza que no tenía defensa. No cuenta la que acababa de capturar algo que valía tanto o más:
    /// eso es un cambio, no un regalo.
    var regalo = false
    var torreEnColumnaAbierta = false
    /// En qué jugada propia movió la dama por primera vez.
    var primeraDeDama: Int?
    var corono = false

    init(_ partida: Partida, humano: Bando) {
        let casa = humano == .blancas ? 0 : 7
        var salieron = Set<Casilla>()
        /// Lo que la persona capturó en su última jugada: dónde y cuánto valía.
        var recienCapturado: (casilla: Casilla, valor: Int)?
        for (i, j) in partida.jugadas.enumerated() where i + 1 < partida.posiciones.count {
            let antes = partida.posiciones[i], despues = partida.posiciones[i + 1]
            guard let movida = antes[j.desde] else { continue }
            let capturada = antes[j.hasta]
            let alPaso = movida.tipo == .peon && j.desde.columna != j.hasta.columna && capturada == nil

            guard antes.turno == humano else {
                // Una jugada del rival: lo que le hizo a quien juega.
                if despues.enJaque { jaquesRecibidos += 1 }
                if let capturada, capturada.bando == humano {
                    if capturada.tipo == .dama { perdioDama = true }
                    let cambio = recienCapturado.map { $0.casilla == j.hasta && $0.valor >= capturada.tipo.valor } ?? false
                    if capturada.tipo != .peon, !cambio, antes.atacantes(de: j.hasta, por: humano).isEmpty { regalo = true }
                }
                continue
            }

            propias += 1
            recienCapturado = capturada.map { (j.hasta, $0.tipo.valor) }
            if propias == 1 {
                abrioAlCentro = movida.tipo == .peon && (j.desde.columna == 3 || j.desde.columna == 4)
                    && abs(j.hasta.fila - j.desde.fila) == 2
            }
            // Una pieza "sale" la primera vez que deja su casilla de partida.
            if j.desde.fila == casa, salieron.insert(j.desde).inserted {
                if movida.tipo == .caballo, j.desde.columna == 1 || j.desde.columna == 6 { caballosFuera.append(propias) }
                if movida.tipo == .alfil, j.desde.columna == 2 || j.desde.columna == 5 { alfilesFuera.append(propias) }
            }
            if movida.tipo == .rey, abs(j.hasta.columna - j.desde.columna) == 2 { enroque = propias }
            if movida.tipo == .dama, primeraDeDama == nil { primeraDeDama = propias }
            if j.corona != nil { corono = true }

            if let capturada {
                capturoCon.insert(movida.tipo)
                capturo.insert(capturada.tipo)
                if antes.atacantes(de: j.hasta, por: humano.rival).isEmpty { capturoSinDefensa = true }
            } else if alPaso {
                capturoCon.insert(.peon)
                capturo.insert(.peon)
            }

            if despues.enJaque {
                jaquesDados += 1
                // Da jaque la pieza que quedó atacando al rey: puede ser la que movió u otra que quedó a la vista.
                if let rey = despues.rey(de: humano.rival), let pieza = despues[j.hasta],
                   despues.atacantes(de: rey, por: humano).contains(j.hasta) {
                    jaqueCon.insert(pieza.tipo)
                }
            }
            if !torreEnColumnaAbierta { torreEnColumnaAbierta = Self.hayTorreLibre(en: despues, de: humano) }
        }
        let ahora = partida.actual
        puedeEnrocar = ahora.enroques.contains(.corto(humano)) || ahora.enroques.contains(.largo(humano))
    }

    /// Si `bando` tiene una torre en una columna donde no queda ningún peón.
    private static func hayTorreLibre(en p: Posicion, de bando: Bando) -> Bool {
        for columna in 0..<8 {
            var torre = false, peon = false
            for fila in 0..<8 {
                guard let pieza = p[Casilla(columna: columna, fila: fila)] else { continue }
                if pieza.tipo == .peon { peon = true }
                if pieza == Pieza(bando: bando, tipo: .torre) { torre = true }
            }
            if torre && !peon { return true }
        }
        return false
    }
}

// MARK: El rango

/// El rango de quien juega: sube con las estrellas. Los nombres sirven para cualquiera.
enum Rango: Int, CaseIterable {
    case aprendiz, centinela, estratega, valiente, prodigio, leyenda

    var nombre: String {
        switch self {
        case .aprendiz: return "Aprendiz"
        case .centinela: return "Centinela"
        case .estratega: return "Estratega"
        case .valiente: return "Valiente"
        case .prodigio: return "Prodigio"
        case .leyenda: return "Leyenda"
        }
    }

    /// Las estrellas que hacen falta para tenerlo.
    var desde: Int { [0, 3, 7, 12, 18, 24][rawValue] }

    var siguiente: Rango? { Rango(rawValue: rawValue + 1) }

    /// El rango que corresponde a esa cantidad de estrellas.
    static func con(estrellas: Int) -> Rango {
        allCases.last { estrellas >= $0.desde } ?? .aprendiz
    }
}
