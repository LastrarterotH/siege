import Foundation

/// Las reglas: cuántas posiciones salen de posiciones conocidas, lectura y escritura de FEN, notación y finales.
func pruebasReglas() {
    print("\nReglas")

    // Cifras publicadas (Chess Programming Wiki, "Perft Results"): si el generador de jugadas tiene un error en
    // enroques, capturas al paso, coronaciones o clavadas, alguna de estas no calza.
    let conocidas: [(String, String, [Int])] = [
        ("inicial", Posicion.fenInicial, [20, 400, 8902, 197_281]),
        ("Kiwipete", "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039, 97_862]),
        ("final con clavadas y al paso", "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812, 43_238]),
        ("coronaciones y jaques", "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467]),
        ("posición 5", "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486, 62_379]),
        ("posición 6", "r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10", [46, 2079, 89_890]),
    ]
    for (nombre, fen, cifras) in conocidas {
        prueba("cuenta de posiciones: \(nombre)") {
            let p = try posicion(fen)
            for (i, esperado) in cifras.enumerated() {
                try igual(p.contar(profundidad: i + 1), esperado)
            }
        }
    }

    prueba("el FEN se lee y se escribe igual") {
        for (_, fen, _) in conocidas {
            try igual(try posicion(fen).fen, fen)
        }
        try igual(Posicion.inicial.fen, Posicion.fenInicial)
    }

    prueba("un FEN que no es una posición jugable se rechaza") {
        try esperar(Posicion(fen: "") == nil)
        try esperar(Posicion(fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBN w KQkq - 0 1") == nil, "fila de siete")
        try esperar(Posicion(fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQQBNR w KQkq - 0 1") == nil, "sin rey blanco")
        try esperar(Posicion(fen: "4k3/8/8/8/8/8/8/4K2P w - - 0 1") == nil, "peón en la primera fila")
        try esperar(Posicion(fen: "4k3/8/8/8/8/8/4R3/4K3 w - - 0 1") == nil, "el que no mueve está en jaque")
        try esperar(Posicion(fen: "4k3/8/8/8/8/8/8/4K3 x - - 0 1") == nil, "turno desconocido")
    }

    prueba("un derecho de enroque sin torre no vale") {
        let p = try posicion("4k3/8/8/8/8/8/8/4K2R w KQkq - 0 1")
        try igual(p.enroques, [.blancoCorto])
    }

    prueba("la casilla al paso solo queda si hay captura legal") {
        // Tras 1. e4 nadie puede capturar al paso: no se anota.
        let tras = Posicion.inicial.mover(try jugada("e2e4"))
        try esperar(tras.alPaso == nil)
        try igual(tras.fen, "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1")
        // Con un peón negro en d4, sí.
        let conPeon = try posicion("4k3/8/8/8/3p4/8/4P3/4K3 w - - 0 1").mover(try jugada("e2e4"))
        try igual(conPeon.alPaso, try casilla("e3"))
        try esperar(conPeon.legales().contains(try jugada("d4e3")))
        // Si capturar al paso deja al rey propio en jaque, no es legal y la casilla se borra.
        let clavada = try posicion("8/8/8/K2pP2r/8/8/8/7k w - d6 0 1")
        try esperar(clavada.alPaso == nil)
        try esperar(!clavada.legales().contains(try jugada("e5d6")))
    }

    prueba("capturar al paso saca el peón de al lado") {
        let p = try posicion("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
        let d = p.mover(try jugada("e5d6"))
        try esperar(d[try casilla("d5")] == nil)
        try igual(d[try casilla("d6")], Pieza(bando: .blancas, tipo: .peon))
        try igual(d.medias, 0)
    }

    prueba("el enroque mueve rey y torre, y no se puede con el camino atacado") {
        let p = try posicion("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        let corto = p.mover(try jugada("e1g1"))
        try igual(corto[try casilla("g1")], Pieza(bando: .blancas, tipo: .rey))
        try igual(corto[try casilla("f1")], Pieza(bando: .blancas, tipo: .torre))
        try esperar(corto[try casilla("h1")] == nil)
        try igual(corto.enroques, [.negroCorto, .negroLargo])
        let largo = p.mover(try jugada("e1c1"))
        try igual(largo[try casilla("d1")], Pieza(bando: .blancas, tipo: .torre))
        // Una torre negra en f8 mira f1: el rey no puede pasar por ahí, pero sí enrocar largo.
        let atacado = try posicion("4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1")
        try esperar(!atacado.legales().contains(try jugada("e1g1")))
        try esperar(atacado.legales().contains(try jugada("e1c1")))
        // En jaque no se enroca.
        let enJaque = try posicion("4r1k1/8/8/8/8/8/8/R3K2R w KQ - 0 1")
        try esperar(enJaque.enJaque)
        try esperar(!enJaque.legales().contains(try jugada("e1g1")) && !enJaque.legales().contains(try jugada("e1c1")))
        // La torre puede pasar por una casilla atacada (b1): el enroque largo sigue valiendo.
        let torreAtacada = try posicion("1r2k3/8/8/8/8/8/8/R3K3 w Q - 0 1")
        try esperar(torreAtacada.legales().contains(try jugada("e1c1")))
    }

    prueba("mover la torre o perderla quita ese enroque") {
        let p = try posicion("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        try igual(p.mover(try jugada("h1h2")).enroques, [.blancoLargo, .negroCorto, .negroLargo])
        try igual(p.mover(try jugada("h1h8")).enroques, [.blancoLargo, .negroLargo])
        try igual(p.mover(try jugada("e1e2")).enroques, [.negroCorto, .negroLargo])
    }

    prueba("la coronación ofrece las cuatro piezas") {
        let p = try posicion("1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1")
        let desdeA7 = p.legales().filter { $0.desde == Casilla("a7") }
        try igual(desdeA7.count, 8)
        try igual(Set(desdeA7.compactMap(\.corona)), [.dama, .torre, .alfil, .caballo])
        let d = p.mover(try jugada("a7b8n"))
        try igual(d[try casilla("b8")], Pieza(bando: .blancas, tipo: .caballo))
    }

    prueba("notación en español") {
        try igual(Posicion.inicial.notacion(try jugada("e2e4")), "e4")
        try igual(Posicion.inicial.notacion(try jugada("g1f3")), "Cf3")
        let abierta = try posicion("rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2")
        try igual(abierta.notacion(try jugada("e4d5")), "exd5")
        try igual(abierta.notacion(try jugada("f1b5")), "Ab5+")
        let alPaso = try posicion("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
        try igual(alPaso.notacion(try jugada("e5d6")), "exd6")
        let enroques = try posicion("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        try igual(enroques.notacion(try jugada("e1g1")), "O-O")
        try igual(enroques.notacion(try jugada("e1c1")), "O-O-O")
        let corona = try posicion("1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1")
        try igual(corona.notacion(try jugada("a7b8q")), "axb8=D+")
        try igual(corona.notacion(try jugada("a7a8r")), "a8=T")
    }

    prueba("la notación aclara cuál de dos piezas iguales mueve") {
        let porColumna = try posicion("R6R/8/8/8/8/8/6k1/4K3 w - - 0 1")
        try igual(porColumna.notacion(try jugada("a8d8")), "Tad8")
        let porFila = try posicion("R7/8/8/8/8/8/6k1/R3K3 w - - 0 1")
        try igual(porFila.notacion(try jugada("a8a4")), "T8a4")
        // Tres damas llegan a c2: una comparte columna con la que mueve y otra comparte fila.
        let lasDos = try posicion("7k/8/8/8/Q3Q3/8/Q7/4K3 w - - 0 1")
        try igual(lasDos.notacion(try jugada("a4c2")), "Da4c2")
    }

    prueba("mate, ahogado y material") {
        let loco = try posicion("rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3")
        try esperar(loco.enJaque && loco.legales().isEmpty)
        let ahogado = try posicion("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
        try esperar(!ahogado.enJaque && ahogado.legales().isEmpty)
        try esperar(try posicion("4k3/8/8/8/8/8/8/4K3 w - - 0 1").materialInsuficiente)
        try esperar(try posicion("4k3/8/8/8/8/8/8/4KB2 w - - 0 1").materialInsuficiente)
        try esperar(try posicion("4k3/8/8/8/8/8/8/4KN2 w - - 0 1").materialInsuficiente)
        try esperar(try posicion("2b1k3/8/8/8/8/8/8/4KB2 w - - 0 1").materialInsuficiente, "alfiles del mismo color")
        try esperar(!(try posicion("1b2k3/8/8/8/8/8/8/4KB2 w - - 0 1").materialInsuficiente), "alfiles de distinto color")
        try esperar(!(try posicion("4k3/8/8/8/8/8/8/4KNN1 w - - 0 1").materialInsuficiente))
        try esperar(!(try posicion("4k3/8/8/8/8/8/4P3/4K3 w - - 0 1").materialInsuficiente))
        try esperar(!Posicion.inicial.materialInsuficiente)
    }

    prueba("las casillas se nombran y se leen") {
        try igual(Casilla(0).nombre, "a1")
        try igual(Casilla(63).nombre, "h8")
        try igual(try casilla("e4").indice, 28)
        try esperar(Casilla("i1") == nil && Casilla("a9") == nil && Casilla("e") == nil)
        try esperar(!Casilla(0).esClara && Casilla(7).esClara)
        try igual(try jugada("e7e8q").corona, .dama)
        try esperar(Jugada(uci: "e7e8k") == nil && Jugada(uci: "e7") == nil)
        try igual(try jugada("a7b8n").uci, "a7b8n")
    }
}

/// La partida: jugar, deshacer, tablas y guardar.
func pruebasPartida() {
    print("\nPartida")

    func jugarTodo(_ textos: String, en partida: inout Partida, linea: Int = #line) throws {
        for t in textos.split(separator: " ") {
            guard partida.jugar(try jugada(String(t))) else { throw Falla(description: "línea \(linea): \(t) no es legal") }
        }
    }

    prueba("el mate del loco termina la partida") {
        var p = Partida()
        try jugarTodo("f2f3 e7e5 g2g4 d8h4", en: &p)
        try igual(p.final, .mate(ganador: .negras))
        try igual(p.anotadas, ["f3", "e5", "g4", "Dh4#"])
        try esperar(p.jugables.isEmpty)
        try esperar(!p.jugar(try jugada("a2a3")), "no se juega después del final")
    }

    prueba("una jugada ilegal no se hace") {
        var p = Partida()
        try esperar(!p.jugar(try jugada("e2e5")))
        try esperar(!p.jugar(try jugada("e7e5")), "no es su turno")
        try igual(p.jugadas.count, 0)
    }

    prueba("la misma posición tres veces son tablas") {
        var p = Partida()
        try jugarTodo("g1f3 g8f6 f3g1 f6g8", en: &p)
        try esperar(p.final == nil, "dos veces no alcanza")
        try jugarTodo("g1f3 g8f6 f3g1", en: &p)
        try esperar(p.final == nil)
        try jugarTodo("f6g8", en: &p)
        try igual(p.final, .repeticion)
    }

    prueba("cincuenta jugadas sin capturas ni peones son tablas") {
        var p = Partida(desde: try posicion("4k3/8/8/8/8/8/8/R3K3 w - - 98 80"))
        try jugarTodo("a1a2", en: &p)
        try esperar(p.final == nil)
        try jugarTodo("e8d8", en: &p)
        try igual(p.final, .cincuenta)
    }

    prueba("el mate vale aunque se cumplan las cincuenta jugadas") {
        var p = Partida(desde: try posicion("6k1/5ppp/8/8/8/8/8/R3K3 w - - 99 80"))
        try jugarTodo("a1a8", en: &p)
        try igual(p.final, .mate(ganador: .blancas))
    }

    prueba("ahogado y falta de material") {
        var p = Partida(desde: try posicion("7k/8/4Q1K1/8/8/8/8/8 w - - 0 1"))
        try jugarTodo("e6f7", en: &p)
        try igual(p.final, .ahogado)
        var q = Partida(desde: try posicion("4k3/8/8/8/8/8/3p4/4K3 w - - 0 1"))
        try jugarTodo("e1d2", en: &q)
        try igual(q.final, .material)
    }

    prueba("deshacer devuelve la posición y la partida sigue") {
        var p = Partida()
        try jugarTodo("f2f3 e7e5 g2g4 d8h4", en: &p)
        try igual(p.deshacer(), try jugada("d8h4"))
        try esperar(p.final == nil)
        try igual(p.anotadas.count, 3)
        try jugarTodo("d7d6", en: &p)
        try igual(p.actual.turno, .blancas)
        p.deshacer(); p.deshacer(); p.deshacer(); p.deshacer()
        try igual(p.actual, Posicion.inicial)
        try esperar(p.deshacer() == nil)
    }

    prueba("una partida guardada se rehace igual") {
        var p = Partida()
        try jugarTodo("e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4", en: &p)
        let datos = try JSONEncoder().encode(p.guardada)
        let leida = try JSONDecoder().decode(Partida.Guardada.self, from: datos)
        let rehecha = Partida(leida)
        try esperar(rehecha == p)
        try esperar(Partida(Partida.Guardada(fen: Posicion.fenInicial, jugadas: ["e2e5"])) == nil, "jugada ilegal")
        try esperar(Partida(Partida.Guardada(fen: "nada", jugadas: [])) == nil, "posición ilegible")
    }
}

/// La mesa: tocar, arrastrar, coronar, deshacer y las fichas.
func pruebasMesa() {
    print("\nMesa")

    func id(_ m: Mesa, _ nombre: String, linea: Int = #line) throws -> Int {
        guard let f = m.fichas.first(where: { $0.casilla == Casilla(nombre) }) else {
            throw Falla(description: "línea \(linea): no hay ficha en \(nombre)")
        }
        return f.id
    }

    prueba("tocar una pieza y después su destino la mueve") {
        var m = Mesa()
        try esperar(m.apretar(try casilla("e2")) == nil)
        try esperar(m.soltar(en: try casilla("e2")) == nil)
        try igual(m.seleccion, try casilla("e2"))
        try igual(Set(m.destinos), [try casilla("e3"), try casilla("e4")])
        try igual(m.apretar(try casilla("e4")), try jugada("e2e4"))
        try esperar(m.seleccion == nil)
        try esperar(m.turnoMotor)
    }

    prueba("arrastrar una pieza hasta su destino la mueve") {
        var m = Mesa()
        m.apretar(try casilla("g1"))
        try igual(m.soltar(en: try casilla("f3")), try jugada("g1f3"))
        try igual(m.partida.anotadas, ["Cf3"])
    }

    prueba("soltar en una casilla que no vale devuelve la pieza y sigue elegida") {
        var m = Mesa()
        m.apretar(try casilla("g1"))
        try esperar(m.soltar(en: try casilla("g5")) == nil)
        try igual(m.seleccion, try casilla("g1"))
        try esperar(m.soltar(en: nil) == nil)
        try igual(m.partida.jugadas.count, 0)
    }

    prueba("tocar de nuevo la pieza elegida la suelta; tocar otra propia la cambia") {
        var m = Mesa()
        m.apretar(try casilla("e2")); m.soltar(en: try casilla("e2"))
        m.apretar(try casilla("d2")); m.soltar(en: try casilla("d2"))
        try igual(m.seleccion, try casilla("d2"))
        m.apretar(try casilla("d2")); m.soltar(en: try casilla("d2"))
        try esperar(m.seleccion == nil)
        m.apretar(try casilla("e2")); m.soltar(en: try casilla("e2"))
        m.apretar(try casilla("a5"))
        try esperar(m.seleccion == nil, "una casilla vacía que no es destino suelta la elección")
    }

    prueba("no se eligen piezas del rival ni fuera de turno") {
        var m = Mesa()
        m.apretar(try casilla("e7"))
        try esperar(m.seleccion == nil)
        m.apretar(try casilla("e2")); m.apretar(try casilla("e4"))
        m.apretar(try casilla("d2"))
        try esperar(m.seleccion == nil, "le toca al motor")
        try esperar(m.jugarMotor(try jugada("e7e5")))
        try esperar(m.turnoHumano)
        try esperar(!m.jugarMotor(try jugada("d2d4")), "el motor no juega en el turno de la persona")
    }

    prueba("coronar pide la pieza y espera") {
        var m = Mesa(partida: Partida(desde: try posicion("1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1")))
        m.apretar(try casilla("a7"))
        try esperar(m.soltar(en: try casilla("b8")) == nil)
        try igual(m.coronacion, Mesa.Coronacion(desde: try casilla("a7"), hasta: try casilla("b8")))
        try igual(m.partida.jugadas.count, 0)
        try esperar(m.apretar(try casilla("a7")) == nil, "con la elección pendiente no se toca el tablero")
        m.cancelarCoronacion()
        try esperar(m.coronacion == nil)
        try igual(m.seleccion, try casilla("a7"))
        m.apretar(try casilla("a8"))
        try igual(m.coronar(.torre), try jugada("a7a8r"))
        try igual(m.partida.anotadas, ["a8=T"])
        try igual(m.fichas.first { $0.casilla == Casilla("a8") }?.pieza, Pieza(bando: .blancas, tipo: .torre))
    }

    prueba("las fichas conservan su identidad al moverse") {
        var m = Mesa(partida: Partida(desde: try posicion("r3k2r/8/8/3pP3/8/8/8/R3K2R w KQkq d6 0 1")))
        try igual(m.fichas.count, 8)
        let rey = try id(m, "e1"), torre = try id(m, "h1"), peon = try id(m, "e5")
        // Al paso: desaparece el peón de d5, no el de la casilla de llegada.
        m.apretar(try casilla("e5")); m.apretar(try casilla("d6"))
        try igual(try id(m, "d6"), peon)
        try esperar(!m.fichas.contains { $0.casilla == Casilla("d5") })
        try esperar(m.jugarMotor(try jugada("a8b8")))
        // Enroque: el rey y la torre siguen siendo los mismos.
        m.apretar(try casilla("e1")); m.apretar(try casilla("g1"))
        try igual(try id(m, "g1"), rey)
        try igual(try id(m, "f1"), torre)
        try igual(m.fichas.count, 7)
        try igual(Set(m.fichas.map(\.id)).count, 7)
    }

    prueba("deshacer quita la jugada propia y la respuesta") {
        var m = Mesa()
        try esperar(!m.puedeDeshacer)
        m.apretar(try casilla("e2")); m.apretar(try casilla("e4"))
        try esperar(m.puedeDeshacer)
        m.jugarMotor(try jugada("e7e5"))
        m.apretar(try casilla("g1")); m.apretar(try casilla("f3"))
        // El motor todavía no contesta: deshacer quita solo la jugada propia.
        try esperar(m.deshacer())
        try igual(m.partida.anotadas, ["e4", "e5"])
        try esperar(m.turnoHumano)
        try esperar(m.deshacer())
        try igual(m.partida.jugadas.count, 0)
        try igual(m.fichas.count, 32)
        try esperar(!m.deshacer())
    }

    prueba("con negras, la primera jugada del motor no se deshace") {
        var m = Mesa(humano: .negras)
        try esperar(m.turnoMotor)
        m.jugarMotor(try jugada("e2e4"))
        try esperar(!m.puedeDeshacer)
        m.apretar(try casilla("e7")); m.apretar(try casilla("e5"))
        m.jugarMotor(try jugada("g1f3"))
        try esperar(m.deshacer())
        try igual(m.partida.anotadas, ["e4"])
        try esperar(m.turnoHumano)
    }

    prueba("cambiar de lado sigue la partida desde donde está") {
        var m = Mesa()
        m.apretar(try casilla("e2")); m.apretar(try casilla("e4"))
        try esperar(m.turnoMotor)
        m.cambiarLado()
        try igual(m.humano, .negras)
        try esperar(m.turnoHumano)
        try igual(m.partida.anotadas, ["e4"])
        m.apretar(try casilla("e7")); m.apretar(try casilla("e5"))
        try esperar(m.turnoMotor)
    }

    prueba("una partida nueva deja el tablero armado") {
        var m = Mesa()
        m.apretar(try casilla("e2")); m.apretar(try casilla("e4"))
        m.nueva()
        try igual(m.partida.actual, Posicion.inicial)
        try igual(m.fichas.count, 32)
        try esperar(m.seleccion == nil && m.turnoHumano)
    }
}
