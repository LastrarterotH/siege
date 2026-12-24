import Foundation

// Con qué se arma y se viste el personaje de quien juega: lo que se elige gratis al crearlo y lo que se compra o se gana.

/// Lo que se elige al crear el personaje, y se puede cambiar cuando se quiera.
enum Vestidor {
    /// Las formas de cara para elegir. La de panda es de Maestro Paltosky.
    static let rostros = Rostro.allCases.filter { $0 != .panda }
    static let peinados = Peinado.allCases
    static let pieles: [UInt32] = [0xFFDCC2, 0xF3BE95, 0xE0A878, 0xD49A6A, 0x9A6240, 0x6B4226]
    static let pelos: [UInt32] = [0x23222A, 0x6A4428, 0xA5672E, 0xD9622B, 0xF0C25A, 0xB4B7C2]
    static let ojos: [UInt32] = [0x5A3A22, 0x3A2A1C, 0x3E8E5A, 0x3F6FB5, 0x7A8A99]
    static let poleras: [UInt32] = [0x3F7BF6, 0xE5281F, 0x2FAE68, 0xFFC43D, 0xFF5C93, 0x8656E8, 0x17B3AE, 0x7C7F8C]
    /// El círculo detrás del retrato, a juego con cada polera.
    static let fondos: [UInt32] = [0xD5E6FF, 0xFFD9D6, 0xCDEFD9, 0xFFEDB3, 0xFFD6E4, 0xE8DDFB, 0xC8F0EE, 0xDCDFE8]

    /// El fondo que le toca a un personaje, según el color de su polera.
    static func fondo(de p: Personaje) -> UInt32 {
        poleras.firstIndex(of: p.colorRopa).map { fondos[$0] } ?? fondos[0]
    }
}

extension Personaje {
    /// El mismo personaje con un cambio.
    func con(_ cambio: (inout Personaje) -> Void) -> Personaje {
        var p = self
        cambio(&p)
        return p
    }
}

extension Categoria {
    /// El nombre de la sección en la tienda.
    var titulo: String {
        switch self {
        case .sombrero: return "Sombreros"
        case .lentes: return "Lentes"
        case .capa: return "Capas"
        case .vello: return "Bigotes"
        case .tinte: return "Tintes"
        case .ropa: return "Trajes"
        }
    }
}

enum Tienda {
    /// Un artículo y lo que le hace al personaje cuando se lo pone.
    private struct Prenda {
        let articulo: Articulo
        let poner: (inout Personaje) -> Void
    }

    private static func prenda(_ id: String, _ nombre: String, _ categoria: Categoria, _ precio: Int = 0, premio: Int? = nil,
                               _ poner: @escaping (inout Personaje) -> Void) -> Prenda {
        Prenda(articulo: Articulo(id: id, nombre: nombre, categoria: categoria, precio: precio, premioDeNivel: premio), poner: poner)
    }

    private static let prendas: [Prenda] = [
        // Sombreros
        prenda("gorra", "Gorra", .sombrero, 80) { $0.sombrero = .gorra; $0.colorSombrero = 0xE5281F },
        prenda("palta", "Capucha de palta", .sombrero, 150) { $0.sombrero = .palta },
        prenda("mago", "Sombrero de mago", .sombrero, 220) { $0.sombrero = .mago; $0.colorSombrero = 0x3F52C9 },
        prenda("corona", "Corona de oro", .sombrero, 400) { $0.sombrero = .corona },
        prenda("olla", "La olla de Pipo", .sombrero, premio: 1) { $0.sombrero = .olla },
        prenda("gorro-bufon", "El gorro de Trasto", .sombrero, premio: 2) { $0.sombrero = .bufon; $0.colorSombrero = 0x8656E8 },
        prenda("casco", "El casco de Brida", .sombrero, premio: 3) { $0.sombrero = .casco; $0.colorSombrero = 0x3F7BF6 },
        prenda("mitra", "La mitra de Fray Sesgo", .sombrero, premio: 4) { $0.sombrero = .mitra; $0.colorSombrero = 0xF6F6F9 },
        prenda("tiara", "La tiara de Dama Brava", .sombrero, premio: 6) { $0.sombrero = .tiara },
        prenda("corona-real", "La corona de Rey Roque", .sombrero, premio: 7) { $0.sombrero = .coronaReal },
        // Lentes
        prenda("lentes", "Lentes redondos", .lentes, 60) { $0.lentes = .redondos },
        prenda("lentes-de-sol", "Lentes de sol", .lentes, 120) { $0.lentes = .deSol },
        prenda("monoculo", "El monóculo de Paltosky", .lentes, premio: 8) { $0.lentes = .monoculo },
        // Capas
        prenda("capa-roja", "Capa roja", .capa, 140) { $0.capa = 0xE5281F; $0.cuelloAlto = false },
        prenda("capa-morada", "Capa morada", .capa, 140) { $0.capa = 0x8656E8; $0.cuelloAlto = false },
        prenda("capa-villano", "Capa de villano", .capa, 260) { $0.capa = 0xE5281F; $0.cuelloAlto = true },
        // Bigotes y barbas
        prenda("bigote", "Bigote", .vello, 70) { $0.vello = .bigote },
        prenda("barba", "Barba", .vello, 130) { $0.vello = .barba },
        prenda("bigote-villano", "Bigote de villano", .vello, 160) { $0.vello = .manubrio },
        // Tintes
        prenda("pelo-azul", "Pelo azul", .tinte, 90) { $0.pelo = 0x3F7BF6 },
        prenda("pelo-rosado", "Pelo rosado", .tinte, 90) { $0.pelo = 0xFF5C93 },
        prenda("pelo-verde", "Pelo verde", .tinte, 90) { $0.pelo = 0x2FAE68 },
        prenda("pelo-morado", "Pelo morado", .tinte, 90) { $0.pelo = 0x8656E8 },
        prenda("pelo-blanco", "Pelo blanco", .tinte, 90) { $0.pelo = 0xF1F1F5 },
        // Trajes
        prenda("vestido", "Vestido de gala", .ropa, 180) { $0.ropa = .vestido; $0.colorRopa = 0xFF5C93 },
        prenda("traje-bufon", "Traje de bufón", .ropa, 200) { $0.ropa = .bufon; $0.colorRopa = 0x8656E8 },
        prenda("traje", "Traje elegante", .ropa, 250) { $0.ropa = .traje; $0.colorRopa = 0x26262E },
        prenda("manto", "Manto real", .ropa, 350) { $0.ropa = .manto; $0.colorRopa = 0x2B58C9 },
        prenda("armadura", "La armadura de Doña Almena", .ropa, premio: 5) { $0.ropa = .armadura; $0.colorRopa = 0x7C7F8C },
        prenda("chaleco", "El chaleco de Paltosky", .ropa, premio: 8) { $0.ropa = .chaleco; $0.colorRopa = 0x2747D6 },
    ]

    /// Todo lo que hay, en el orden de la tienda.
    static let articulos: [Articulo] = prendas.map(\.articulo)

    static func articulo(_ id: String) -> Articulo? { articulos.first { $0.id == id } }

    /// Los de una sección: primero lo que se compra, del más barato al más caro; después los premios, por rival.
    static func de(_ categoria: Categoria) -> [Articulo] {
        let suyos = articulos.filter { $0.categoria == categoria }
        return suyos.filter { $0.premioDeNivel == nil }.sorted { $0.precio < $1.precio }
            + suyos.filter { $0.premioDeNivel != nil }.sorted { ($0.premioDeNivel ?? 0) < ($1.premioDeNivel ?? 0) }
    }

    /// Lo que regala el rival de ese nivel la primera vez que se le gana.
    static func premios(deNivel n: Int) -> [Articulo] { articulos.filter { $0.premioDeNivel == n } }

    /// El personaje con lo que lleva puesto, uno por categoría. Lo que no reconoce, lo ignora.
    static func vestir(_ base: Personaje, con puestos: [Categoria: String]) -> Personaje {
        var p = base
        for categoria in Categoria.allCases {
            guard let id = puestos[categoria], let prenda = prendas.first(where: { $0.articulo.id == id }),
                  prenda.articulo.categoria == categoria else { continue }
            prenda.poner(&p)
        }
        return p
    }

    static func vestir(_ base: Personaje, con perfil: Perfil) -> Personaje {
        var puestos: [Categoria: String] = [:]
        for c in Categoria.allCases { puestos[c] = perfil.puesto(c) }
        return vestir(base, con: puestos)
    }

    /// Cómo se vería con ese artículo, además de lo que ya lleva en las otras categorías.
    static func probar(_ a: Articulo, sobre base: Personaje, con perfil: Perfil) -> Personaje {
        var puestos: [Categoria: String] = [:]
        for c in Categoria.allCases { puestos[c] = perfil.puesto(c) }
        puestos[a.categoria] = a.id
        return vestir(base, con: puestos)
    }
}

// MARK: Cobrar una partida

enum Resultado: Equatable { case victoria, derrota, tablas }

/// Un reto del rival, tal como quedó al terminar la partida.
struct RetoCobrado: Equatable, Identifiable {
    let reto: Reto
    /// Se logró en esta partida.
    let logrado: Bool
    /// Es la primera vez que se logra: suma una estrella.
    let nueva: Bool
    /// La estrella ya estaba ganada de antes.
    let teniaEstrella: Bool

    var id: String { reto.id }
    /// La estrella se ve encendida: recién ganada o ganada antes.
    var encendida: Bool { logrado || teniaEstrella }
}

/// Lo que dejó una partida terminada: qué se logró, cuánto suma y qué se ganó.
struct Cierre: Equatable {
    let resultado: Resultado
    /// Los logros de las jugadas y los del final.
    let marcador: Marcador
    /// Lo que regaló el rival, si es la primera vez que se le gana.
    let premios: [Articulo]
    /// El nivel del rival que se abrió con esta victoria.
    let abierto: Int?
    /// Los tres retos del rival y cómo quedaron.
    var retos: [RetoCobrado] = []
    /// El rango al que se subió con las estrellas de esta partida.
    var rangoNuevo: Rango? = nil
    /// El reto del día, si se cumplió con esta partida por primera vez en el día; y la racha que quedó.
    var retoDelDia: Reto? = nil
    var racha = 0
    /// Las medallas que se ganaron con esta partida.
    var medallasNuevas: [Medalla] = []

    var total: Int { marcador.total }
    /// Cuántas estrellas nuevas dejó la partida.
    var estrellasNuevas: Int { retos.filter(\.nueva).count }
}

extension Puntos {
    /// Los logros de las jugadas que hizo `humano` en la partida. Sale de las jugadas: si se deshace una, su logro se va con ella.
    static func marcador(de partida: Partida, humano: Bando) -> Marcador {
        var m = Marcador()
        for (i, j) in partida.jugadas.enumerated() where partida.posiciones[i].turno == humano {
            m.anotar(logros(de: j, antes: partida.posiciones[i], despues: partida.posiciones[i + 1]))
        }
        return m
    }
}

extension Marcador {
    /// Los logros para el resumen del final: todas las capturas en una sola línea y el resto agrupado.
    var resumen: [(texto: String, veces: Int, puntos: Int)] {
        var capturas = 0, puntosDeCapturas = 0
        var otros = Marcador()
        for l in logros {
            if case .captura = l { capturas += 1; puntosDeCapturas += l.puntos } else { otros.anotar([l]) }
        }
        var lista: [(texto: String, veces: Int, puntos: Int)] = []
        if capturas > 0 { lista.append((capturas == 1 ? "Capturaste una pieza" : "Capturaste piezas", capturas, puntosDeCapturas)) }
        return lista + otros.agrupados
    }

    /// El resumen corto: lo que se hizo en el tablero (capturas, jaques, enroque, coronación y mate) en una sola
    /// línea, y después lo del final. Los puntos de cada jugada ya se vieron cuando se ganaron.
    var resumenCorto: [(texto: String, veces: Int, puntos: Int)] {
        var enElTablero = 0
        var otros = Marcador()
        for l in logros {
            switch l {
            case .captura, .jaque, .enroque, .coronacion, .mate: enElTablero += l.puntos
            default: otros.anotar([l])
            }
        }
        var lista: [(texto: String, veces: Int, puntos: Int)] = []
        if enElTablero > 0 { lista.append(("Tus jugadas en el tablero", 1, enElTablero)) }
        return lista + otros.agrupados
    }
}

extension Perfil {
    /// Cobra una partida terminada: suma sus puntos, la registra y guarda los premios. Devuelve nil si no ha terminado.
    /// Hay que llamarla una sola vez por partida. Con `hoy` (un `Dia.numero`) también cuenta el reto de ese día.
    mutating func cobrar(_ partida: Partida, humano: Bando, nivel: Int, deshizo: Bool, hoy: Int? = nil) -> Cierre? {
        guard let final = partida.final else { return nil }
        let yaVencido = vencidos.contains(nivel)
        let medallasAntes = medallas
        var marcador = Puntos.marcador(de: partida, humano: humano)
        marcador.anotar(Puntos.cierre(final: final, humano: humano, nivel: nivel, deshizo: deshizo, yaVencido: yaVencido))

        // Los retos del rival: cada uno que se logra por primera vez deja una estrella, se gane o se pierda.
        let rangoAntes = rango
        var retos: [RetoCobrado] = []
        for reto in Retos.de(nivel: nivel) {
            let logrado = reto.estado(en: partida, humano: humano, deshizo: deshizo) == .logrado
            let tenia = tieneEstrella(reto)
            let nueva = logrado && ganarEstrella(reto)
            if nueva { marcador.anotar([.estrella]) }
            retos.append(RetoCobrado(reto: reto, logrado: logrado, nueva: nueva, teniaEstrella: tenia))
        }

        // El reto del día: una vez por día, en cualquier partida y contra cualquier rival.
        var delDia: Reto?
        if let hoy {
            let reto = RetoDelDia.de(dia: hoy)
            if reto.estado(en: partida, humano: humano, deshizo: deshizo) == .logrado, cumplirElDia(hoy) {
                delDia = reto
                marcador.anotar([.retoDelDia])
            }
        }

        let resultado: Resultado
        if let ganador = final.ganador { resultado = ganador == humano ? .victoria : .derrota } else { resultado = .tablas }

        let antes = nivelAbierto
        sumar(marcador.total)
        registrar(partidaGanada: resultado == .victoria, nivel: nivel)
        var premios: [Articulo] = []
        if resultado == .victoria && !yaVencido {
            premios = Tienda.premios(deNivel: nivel).filter { !tiene($0) }
            for p in premios { ganarPremio(p) }
        }
        // Se abrió alguien si el nivel más alto que se puede jugar subió y todavía está por vencer:
        // después del último rival no queda nadie más.
        let nuevo = nivelAbierto > antes && !vencidos.contains(nivelAbierto) ? nivelAbierto : nil
        let nuevas = ganarMedallas(de: PartidaTerminada(partida: partida, humano: humano, deshizo: deshizo), antes: medallasAntes)
        return Cierre(resultado: resultado, marcador: marcador, premios: premios, abierto: nuevo, retos: retos,
                      rangoNuevo: rango != rangoAntes ? rango : nil, retoDelDia: delDia, racha: hoy.map { racha(hoy: $0) } ?? 0,
                      medallasNuevas: nuevas)
    }
}
