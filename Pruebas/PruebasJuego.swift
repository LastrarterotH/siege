import Foundation

/// La capa de juego para niños: piezas en peligro, caras de los personajes, puntos y perfil.
func pruebasJuego() {
    print("\nAmenazas, ánimos, puntos y perfil")

    func nombres(_ cs: [Casilla]) -> [String] { cs.map(\.nombre) }

    /// Una mesa desde un FEN, con las jugadas dadas ya hechas por ambos bandos.
    func mesa(_ fen: String, _ humano: Bando = .blancas, jugadas: [String] = [], linea: Int = #line) throws -> Mesa {
        var partida = Partida(desde: try posicion(fen, linea: linea))
        for texto in jugadas {
            guard partida.jugar(try jugada(texto, linea: linea)) else { throw Falla(description: "línea \(linea): \(texto) no es legal") }
        }
        return Mesa(partida: partida, humano: humano)
    }

    // MARK: Atacantes y defensores

    prueba("los valores de las piezas") {
        try igual(Tipo.allCases.map(\.valor), [1, 3, 3, 5, 9, 100])
    }

    prueba("un peón ataca en diagonal hacia adelante, cada bando a su lado") {
        let b = try posicion("4k3/8/8/8/4P3/8/8/4K3 w - - 0 1")
        try igual(nombres(b.atacantes(de: try casilla("d5"), por: .blancas)), ["e4"])
        try igual(nombres(b.atacantes(de: try casilla("f5"), por: .blancas)), ["e4"])
        try igual(nombres(b.atacantes(de: try casilla("e5"), por: .blancas)), [])
        try igual(nombres(b.atacantes(de: try casilla("d3"), por: .blancas)), [])
        let n = try posicion("4k3/8/8/4p3/8/8/8/4K3 w - - 0 1")
        try igual(nombres(n.atacantes(de: try casilla("d4"), por: .negras)), ["e5"])
        try igual(nombres(n.atacantes(de: try casilla("d6"), por: .negras)), [])
    }

    prueba("un caballo ataca en L y salta por encima") {
        let p = try posicion("4k3/8/8/8/3N4/8/8/4K3 w - - 0 1")
        for destino in ["e6", "f5", "f3", "c2", "b3", "b5", "c6"] {
            try igual(nombres(p.atacantes(de: try casilla(destino), por: .blancas)), ["d4"])
        }
        try igual(nombres(p.atacantes(de: try casilla("d5"), por: .blancas)), [])
        let tapado = try posicion("4k3/8/8/3P4/2PNP3/3P4/8/4K3 w - - 0 1")
        try igual(nombres(tapado.atacantes(de: try casilla("f3"), por: .blancas)), ["d4"])
    }

    prueba("un alfil ataca en diagonal y una pieza en medio lo detiene") {
        let libre = try posicion("4k3/8/8/8/8/8/8/2B1K3 w - - 0 1")
        try igual(nombres(libre.atacantes(de: try casilla("f4"), por: .blancas)), ["c1"])
        try igual(nombres(libre.atacantes(de: try casilla("c3"), por: .blancas)), [])
        let tapado = try posicion("4k3/8/8/8/8/4N3/8/2B1K3 w - - 0 1")
        try igual(nombres(tapado.atacantes(de: try casilla("f4"), por: .blancas)), [])
        try igual(nombres(tapado.atacantes(de: try casilla("e3"), por: .blancas)), ["c1"])
    }

    prueba("una torre ataca en línea recta y una pieza en medio la detiene") {
        let libre = try posicion("4k3/8/8/8/8/8/8/R3K3 w - - 0 1")
        try igual(nombres(libre.atacantes(de: try casilla("a8"), por: .blancas)), ["a1"])
        try igual(nombres(libre.atacantes(de: try casilla("c1"), por: .blancas)), ["a1"])
        try igual(nombres(libre.atacantes(de: try casilla("b2"), por: .blancas)), [])
        let tapado = try posicion("4k3/8/8/8/8/8/P7/R3K3 w - - 0 1")
        try igual(nombres(tapado.atacantes(de: try casilla("a8"), por: .blancas)), [])
        try igual(nombres(tapado.atacantes(de: try casilla("a2"), por: .blancas)), ["a1"])
    }

    prueba("una dama ataca en línea y en diagonal, pero no como caballo") {
        let p = try posicion("4k3/8/8/8/3Q4/8/8/4K3 w - - 0 1")
        for destino in ["g7", "d8", "h4", "a1", "c3", "a4"] {
            try igual(nombres(p.atacantes(de: try casilla(destino), por: .blancas)), ["d4"])
        }
        try igual(nombres(p.atacantes(de: try casilla("e6"), por: .blancas)), [])
        let tapada = try posicion("4k3/8/8/3p4/3Q4/8/8/4K3 w - - 0 1")
        try igual(nombres(tapada.atacantes(de: try casilla("d8"), por: .blancas)), [])
    }

    prueba("un rey ataca las casillas de al lado y nada más lejos") {
        let p = try posicion("4k3/8/8/8/8/8/8/4K3 w - - 0 1")
        try igual(nombres(p.atacantes(de: try casilla("d2"), por: .blancas)), ["e1"])
        try igual(nombres(p.atacantes(de: try casilla("f1"), por: .blancas)), ["e1"])
        try igual(nombres(p.atacantes(de: try casilla("e3"), por: .blancas)), [])
    }

    prueba("los defensores son los atacantes de una casilla propia, en orden") {
        let p = try posicion("4k3/8/8/8/8/8/8/R3K2R w - - 0 1")
        try igual(nombres(p.atacantes(de: try casilla("e1"), por: .blancas)), ["a1", "h1"])
        try igual(nombres(p.atacantes(de: try casilla("e1"), por: .negras)), [])
    }

    prueba("una pieza clavada o un turno ajeno no cambian quién ataca") {
        let clavado = try posicion("4k3/4r3/8/8/8/8/4N3/4K3 w - - 0 1")
        try igual(nombres(clavado.atacantes(de: try casilla("d4"), por: .blancas)), ["e2"])
        try igual(nombres(clavado.atacantes(de: try casilla("e2"), por: .negras)), ["e7"])
        let turnoNegro = try posicion("4k3/8/8/8/3N4/8/8/4K3 b - - 0 1")
        try igual(nombres(turnoNegro.atacantes(de: try casilla("e6"), por: .blancas)), ["d4"])
    }

    // MARK: Piezas colgadas y material

    prueba("una pieza atacada y sin defensa está colgada") {
        let p = try posicion("4k3/8/8/3n4/8/8/8/3QK3 w - - 0 1")
        try igual(nombres(p.colgadas(de: .negras)), ["d5"])
        try igual(nombres(p.colgadas(de: .blancas)), [])
    }

    prueba("una pieza defendida pero atacada por una menor está colgada") {
        let p = try posicion("3rk3/8/8/3q4/4P3/8/8/4K3 w - - 0 1")
        try igual(nombres(p.colgadas(de: .negras)), ["d5"])
    }

    prueba("una pieza defendida y atacada por una mayor no está colgada") {
        let dama = try posicion("4k3/8/4p3/3p4/8/8/8/3QK3 w - - 0 1")
        try igual(nombres(dama.colgadas(de: .negras)), [])
        let igualValor = try posicion("4k3/8/4p3/3n4/8/8/6B1/4K3 w - - 0 1")
        try igual(nombres(igualValor.colgadas(de: .negras)), [])
    }

    prueba("el rey nunca cuenta como colgado") {
        let jaque = try posicion("4k2R/8/8/8/8/8/8/4K3 b - - 0 1")
        try igual(nombres(jaque.colgadas(de: .negras)), [])
        try igual(nombres(jaque.colgadas(de: .blancas)), [])
    }

    prueba("las colgadas salen ordenadas por casilla") {
        let p = try posicion("4k3/8/8/3n4/p7/8/8/3QK3 w - - 0 1")
        try igual(nombres(p.colgadas(de: .negras)), ["a4", "d5"])
    }

    prueba("el material suma los valores sin el rey") {
        try igual(Posicion.inicial.material(de: .blancas), 39)
        try igual(Posicion.inicial.material(de: .negras), 39)
        let p = try posicion("4k3/8/8/8/8/8/P7/N3K3 w - - 0 1")
        try igual(p.material(de: .blancas), 4)
        try igual(p.material(de: .negras), 0)
    }

    // MARK: Ánimos

    let inicio = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    let mateEnLaOctava = "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1"
    let ahogadoFen = "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"
    let enJaqueBlanco = "4k3/8/8/8/8/8/4r3/4K3 w - - 0 1"
    let caballoColgado = "4k3/8/8/3n4/8/8/8/3QK3 b - - 0 1"

    prueba("la partida tranquila deja a los dos tranquilos") {
        let a = try mesa(inicio).animos(pensando: false)
        try igual(a, Animos(jugador: .tranquilo, rival: .tranquilo))
    }

    prueba("mate ganado por la persona: ella festeja y el rival se pone triste") {
        let a = try mesa(mateEnLaOctava, .blancas, jugadas: ["a1a8"]).animos(pensando: false)
        try igual(a, Animos(jugador: .festejando, rival: .triste))
    }

    prueba("mate perdido por la persona: ella se pone triste y el rival festeja") {
        let a = try mesa(mateEnLaOctava, .negras, jugadas: ["a1a8"]).animos(pensando: true)
        try igual(a, Animos(jugador: .triste, rival: .festejando))
    }

    prueba("tablas dejan a los dos tranquilos, aunque el rival esté pensando") {
        let a = try mesa(ahogadoFen).animos(pensando: true)
        try igual(a, Animos(jugador: .tranquilo, rival: .tranquilo))
    }

    prueba("coronación pendiente: ella contenta y el rival preocupado") {
        var m = try mesa("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
        m.apretar(try casilla("a7"))
        m.apretar(try casilla("a8"))
        try esperar(m.coronacion != nil, "tendría que haber una coronación pendiente")
        try igual(m.animos(pensando: false), Animos(jugador: .contento, rival: .preocupado))
    }

    prueba("en jaque le toca a la persona: ella se asusta y el rival confía") {
        try igual(try mesa(enJaqueBlanco).animos(pensando: false), Animos(jugador: .asustado, rival: .confiado))
    }

    prueba("en jaque le toca al rival: ella confía y él se asusta") {
        try igual(try mesa(enJaqueBlanco, .negras).animos(pensando: false), Animos(jugador: .confiado, rival: .asustado))
    }

    prueba("pieza colgada de la persona: ella se preocupa y el rival confía") {
        try igual(try mesa(caballoColgado, .negras).animos(pensando: false), Animos(jugador: .preocupado, rival: .confiado))
    }

    prueba("pieza elegida sin peligro: ella piensa") {
        var m = try mesa(inicio)
        m.apretar(try casilla("e2"))
        try esperar(m.seleccion != nil)
        try igual(m.animos(pensando: false), Animos(jugador: .pensando, rival: .tranquilo))
    }

    prueba("el rival que piensa lo muestra") {
        try igual(try mesa(inicio).animos(pensando: true).rival, .pensando)
    }

    prueba("la persona captura: contenta; el rival se preocupa o se enoja según la pieza") {
        let peon = try mesa("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1", jugadas: ["e4d5"]).animos(pensando: false)
        try igual(peon, Animos(jugador: .contento, rival: .preocupado))
        let caballo = try mesa("4k3/8/8/3n4/4P3/8/8/4K3 w - - 0 1", jugadas: ["e4d5"]).animos(pensando: false)
        try igual(caballo, Animos(jugador: .contento, rival: .enojado))
    }

    prueba("el rival captura una pieza de valor: ella se pone triste y él contento") {
        let m = try mesa("4k3/8/8/3n4/8/2B5/7P/4K3 b - - 0 1", jugadas: ["d5c3"])
        try igual(m.animos(pensando: false), Animos(jugador: .triste, rival: .contento))
    }

    prueba("el rival captura un peón: ella sigue tranquila") {
        let m = try mesa("4k3/8/8/8/3p4/4P3/8/4K3 b - - 0 1", jugadas: ["d4e3"])
        try igual(m.animos(pensando: false), Animos(jugador: .tranquilo, rival: .contento))
    }

    prueba("la ventaja de material da confianza a quien la tiene") {
        let ventaja4 = try mesa("4k3/8/8/8/8/8/P7/N3K3 w - - 0 1").animos(pensando: false)
        try igual(ventaja4, Animos(jugador: .confiado, rival: .tranquilo))
        let ventaja5 = try mesa("4k3/8/8/8/8/8/P7/R3K3 w - - 0 1").animos(pensando: false)
        try igual(ventaja5, Animos(jugador: .confiado, rival: .preocupado))
        let atras = try mesa("4k2r/8/8/8/8/8/P7/4K3 w - - 0 1").animos(pensando: false)
        try igual(atras, Animos(jugador: .tranquilo, rival: .confiado))
    }

    prueba("prioridad: el jaque gana a la pieza colgada") {
        let m = try mesa("4r1k1/8/8/8/8/3b4/8/1N2K3 w - - 0 1")
        try esperar(!m.partida.actual.colgadas(de: .blancas).isEmpty, "el caballo tendría que estar colgado")
        try igual(m.animos(pensando: false).jugador, .asustado)
    }

    prueba("prioridad: la pieza colgada gana a la pieza elegida") {
        var m = try mesa(caballoColgado, .negras)
        m.apretar(try casilla("d5"))
        try esperar(m.seleccion != nil)
        try igual(m.animos(pensando: false).jugador, .preocupado)
    }

    prueba("prioridad: la captura gana a la ventaja de material") {
        let m = try mesa("4k3/8/8/3p4/4P3/8/8/R3K3 w - - 0 1", jugadas: ["e4d5"])
        try igual(m.animos(pensando: false).jugador, .contento)
    }

    prueba("prioridad: el rival enojado gana a pensar, y pensar gana a su propia captura") {
        let enojado = try mesa("4k3/8/8/3n4/4P3/8/8/4K3 w - - 0 1", jugadas: ["e4d5"])
        try igual(enojado.animos(pensando: true).rival, .enojado)
        let suya = try mesa("4k3/8/8/3n4/8/2B5/7P/4K3 b - - 0 1", jugadas: ["d5c3"])
        try igual(suya.animos(pensando: true).rival, .pensando)
    }

    prueba("prioridad: el mate gana a todo lo demás") {
        var m = try mesa(mateEnLaOctava, .blancas, jugadas: ["a1a8"])
        try igual(m.animos(pensando: true), Animos(jugador: .festejando, rival: .triste))
        m.apretar(try casilla("e1"))
        try igual(m.animos(pensando: true), Animos(jugador: .festejando, rival: .triste))
    }

    // MARK: Logros de una jugada

    func logros(_ fen: String, _ uci: String, linea: Int = #line) throws -> [Logro] {
        let antes = try posicion(fen, linea: linea)
        let j = try jugada(uci, linea: linea)
        return Puntos.logros(de: j, antes: antes, despues: antes.mover(j))
    }

    prueba("capturar da puntos según la pieza") {
        try igual(try logros("4k3/8/8/3n4/4P3/8/8/4K3 w - - 0 1", "e4d5"), [.captura(.caballo)])
        try igual(try logros("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1", "e4d5"), [.captura(.peon)])
    }

    prueba("la captura al paso cuenta como captura de peón") {
        try igual(try logros("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1", "e5d6"), [.captura(.peon)])
    }

    prueba("un peón que avanza no captura") {
        try igual(try logros("4k3/8/8/8/4P3/8/8/4K3 w - - 0 1", "e4e5"), [])
    }

    prueba("el enroque corto y el largo dan logro; mover el rey una casilla no") {
        try igual(try logros("4k3/8/8/8/8/8/8/4K2R w K - 0 1", "e1g1"), [.enroque])
        try igual(try logros("4k3/8/8/8/8/8/8/R3K3 w Q - 0 1", "e1c1"), [.enroque])
        try igual(try logros("4k3/8/8/8/8/8/8/4K3 w - - 0 1", "e1e2"), [])
    }

    prueba("coronar con y sin captura") {
        try igual(try logros("4k3/P7/8/8/8/8/8/4K3 w - - 0 1", "a7a8n"), [.coronacion])
        try igual(try logros("1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1", "a7b8n"), [.captura(.caballo), .coronacion])
        try igual(try logros("4k3/P7/8/8/8/8/8/4K3 w - - 0 1", "a7a8q"), [.coronacion, .jaque])
    }

    prueba("dar jaque y dar mate (el mate reemplaza al jaque)") {
        try igual(try logros("4k3/8/8/8/8/8/8/R3K3 w - - 0 1", "a1a8"), [.jaque])
        try igual(try logros(mateEnLaOctava, "a1a8"), [.mate])
        try igual(try logros("r3k3/8/8/8/8/8/8/R3K3 w - - 0 1", "a1a8"), [.captura(.torre), .jaque])
    }

    prueba("los puntos y los textos de cada logro") {
        let puntos: [(Logro, Int)] = [
            (.captura(.peon), 5), (.captura(.caballo), 15), (.captura(.alfil), 15), (.captura(.torre), 25),
            (.captura(.dama), 45), (.jaque, 5), (.enroque, 10), (.coronacion, 20), (.mate, 50),
            (.victoria(nivel: 3), 100), (.primeraVictoria(nivel: 3), 150), (.sinDeshacer, 30),
            (.tablas(nivel: 4), 40), (.derrota, 10),
        ]
        for (logro, esperados) in puntos { try igual(logro.puntos, esperados) }
        try igual(Logro.captura(.caballo).texto, "Capturaste un caballo")
        try igual(Logro.jaque.texto, "Diste jaque")
        try igual(Logro.enroque.texto, "Te enrocaste")
        try igual(Logro.coronacion.texto, "Coronaste un peón")
        try igual(Logro.mate.texto, "¡Jaque mate!")
        try igual(Logro.victoria(nivel: 1).texto, "Ganaste la partida")
        try igual(Logro.primeraVictoria(nivel: 1).texto, "Primera victoria contra este rival")
        try igual(Logro.sinDeshacer.texto, "Sin deshacer ninguna jugada")
        try igual(Logro.tablas(nivel: 1).texto, "Empataste")
        try igual(Logro.derrota.texto, "Jugaste hasta el final")
        for t in Tipo.allCases { try esperar(!Logro.captura(t).texto.contains("—")) }
    }

    // MARK: Cierre de la partida

    prueba("cierre: victoria con primera vez y sin deshacer") {
        try igual(Puntos.cierre(final: .mate(ganador: .blancas), humano: .blancas, nivel: 2, deshizo: false, yaVencido: false),
                  [.victoria(nivel: 2), .primeraVictoria(nivel: 2), .sinDeshacer])
        try igual(Puntos.cierre(final: .mate(ganador: .blancas), humano: .blancas, nivel: 2, deshizo: true, yaVencido: true),
                  [.victoria(nivel: 2)])
        try igual(Puntos.cierre(final: .mate(ganador: .negras), humano: .negras, nivel: 5, deshizo: true, yaVencido: false),
                  [.victoria(nivel: 5), .primeraVictoria(nivel: 5)])
    }

    prueba("cierre: derrota") {
        try igual(Puntos.cierre(final: .mate(ganador: .negras), humano: .blancas, nivel: 2, deshizo: false, yaVencido: false), [.derrota])
    }

    prueba("cierre: cualquier tabla") {
        for final in [Final.ahogado, .repeticion, .cincuenta, .material] {
            try igual(Puntos.cierre(final: final, humano: .negras, nivel: 3, deshizo: false, yaVencido: true), [.tablas(nivel: 3)])
        }
    }

    // MARK: Marcador

    prueba("el marcador suma y agrupa los logros iguales en orden de aparición") {
        var m = Marcador()
        try igual(m.total, 0)
        try esperar(m.agrupados.isEmpty)
        m.anotar([.captura(.peon), .jaque])
        m.anotar([.captura(.peon)])
        m.anotar([])
        m.anotar([.captura(.torre)])
        try igual(m.total, 5 + 5 + 5 + 25)
        let g = m.agrupados
        try igual(g.map(\.texto), ["Capturaste un peón", "Diste jaque", "Capturaste una torre"])
        try igual(g.map(\.veces), [2, 1, 1])
        try igual(g.map(\.puntos), [10, 5, 25])
        try igual(g.reduce(0) { $0 + $1.puntos }, m.total)
    }

    prueba("el marcador va y vuelve por JSON") {
        var m = Marcador()
        m.anotar([.captura(.dama), .victoria(nivel: 3), .tablas(nivel: 1), .mate])
        let datos = try JSONEncoder().encode(m)
        try igual(try JSONDecoder().decode(Marcador.self, from: datos), m)
    }

    // MARK: Perfil

    let sombrero = Articulo(id: "sombrero-copa", nombre: "Sombrero de copa", categoria: .sombrero, precio: 100, premioDeNivel: nil)
    let gorro = Articulo(id: "gorro", nombre: "Gorro", categoria: .sombrero, precio: 50, premioDeNivel: nil)
    let capa = Articulo(id: "capa-roja", nombre: "Capa roja", categoria: .capa, precio: 80, premioDeNivel: nil)
    let corona = Articulo(id: "corona", nombre: "Corona", categoria: .sombrero, precio: 0, premioDeNivel: 3)

    prueba("un perfil nuevo parte en cero") {
        let p = Perfil(nombre: "Mateo")
        try igual(p.nombre, "Mateo")
        try igual(p.puntos, 0)
        try igual(p.partidas, 0)
        try igual(p.victorias, 0)
        try esperar(p.comprados.isEmpty && p.puestos.isEmpty && p.vencidos.isEmpty)
        try igual(p.nivelAbierto, 1)
    }

    prueba("no se puede comprar sin puntos alcanzados") {
        var p = Perfil(nombre: "Mateo")
        p.sumar(99)
        try esperar(!p.puedeComprar(sombrero))
        try esperar(!p.comprar(sombrero))
        try igual(p.puntos, 99)
        try esperar(!p.tiene(sombrero))
    }

    prueba("comprar descuenta, guarda y no lo pone; comprarlo dos veces no cobra de nuevo") {
        var p = Perfil(nombre: "Mateo")
        p.sumar(250)
        try esperar(p.puedeComprar(sombrero))
        try esperar(p.comprar(sombrero))
        try igual(p.puntos, 150)
        try esperar(p.tiene(sombrero))
        try igual(p.puesto(.sombrero), nil)
        try esperar(!p.puedeComprar(sombrero))
        try esperar(!p.comprar(sombrero))
        try igual(p.puntos, 150)
    }

    prueba("un premio no se compra, se gana sin cobrar") {
        var p = Perfil(nombre: "Mateo")
        p.sumar(1000)
        try esperar(!p.puedeComprar(corona))
        try esperar(!p.comprar(corona))
        try igual(p.puntos, 1000)
        p.ganarPremio(corona)
        try esperar(p.tiene(corona))
        try igual(p.puntos, 1000)
    }

    prueba("ponerse algo exige tenerlo, reemplaza lo de su categoría y se puede quitar") {
        var p = Perfil(nombre: "Mateo")
        p.sumar(500)
        try esperar(!p.poner(gorro))
        try igual(p.puesto(.sombrero), nil)
        p.comprar(gorro)
        p.comprar(sombrero)
        p.comprar(capa)
        try esperar(p.poner(gorro))
        try igual(p.puesto(.sombrero), "gorro")
        try esperar(p.poner(sombrero))
        try igual(p.puesto(.sombrero), "sombrero-copa")
        try esperar(p.poner(capa))
        try igual(p.puesto(.capa), "capa-roja")
        try igual(p.puesto(.sombrero), "sombrero-copa")
        p.quitar(.sombrero)
        try igual(p.puesto(.sombrero), nil)
        try igual(p.puesto(.capa), "capa-roja")
        try esperar(p.tiene(sombrero))
    }

    prueba("los niveles se abren de a uno al vencer, hasta el octavo") {
        var p = Perfil(nombre: "Mateo")
        try esperar(p.abierto(1) && !p.abierto(2))
        p.registrar(partidaGanada: false, nivel: 1)
        try igual(p.nivelAbierto, 1)
        try igual(p.partidas, 1)
        try igual(p.victorias, 0)
        p.registrar(partidaGanada: true, nivel: 1)
        try igual(p.nivelAbierto, 2)
        try esperar(p.abierto(2) && !p.abierto(3))
        p.registrar(partidaGanada: true, nivel: 4)
        try igual(p.nivelAbierto, 5)
        try igual(p.partidas, 3)
        try igual(p.victorias, 2)
        try igual(p.vencidos, [1, 4])
        p.registrar(partidaGanada: true, nivel: 8)
        try igual(p.nivelAbierto, 8)
        try esperar(p.abierto(8))
    }

    prueba("el perfil va y vuelve por JSON sin perder nada") {
        var p = Perfil(nombre: "Mateo")
        p.sumar(400)
        p.comprar(sombrero)
        p.comprar(capa)
        p.ganarPremio(corona)
        p.poner(sombrero)
        p.poner(capa)
        p.registrar(partidaGanada: true, nivel: 2)
        p.registrar(partidaGanada: false, nivel: 3)
        guard let datos = p.datos, let vuelto = Perfil(datos: datos) else { throw Falla(description: "no pude guardar o leer el perfil") }
        try igual(vuelto, p)
        try igual(vuelto.puesto(.capa), "capa-roja")
        try igual(vuelto.puntos, 220)
    }

    prueba("un perfil viejo al que le faltan claves sigue abriendo") {
        let viejo = Data(#"{"nombre":"Ana","puntos":70}"#.utf8)
        guard let p = Perfil(datos: viejo) else { throw Falla(description: "no abrió el perfil viejo") }
        try igual(p.nombre, "Ana")
        try igual(p.puntos, 70)
        try igual(p.partidas, 0)
        try igual(p.nivelAbierto, 1)
        try esperar(p.comprados.isEmpty && p.puestos.isEmpty)
        let vacio = Data("{}".utf8)
        try esperar(Perfil(datos: vacio) != nil)
        try esperar(Perfil(datos: Data("no es json".utf8)) == nil)
    }
}
