import Foundation

/// Una partida desde sus jugadas ("e2e4 e7e5"), o falla la prueba.
func partidaJugada(_ jugadas: String, desde fen: String = Posicion.fenInicial, linea: Int = #line) throws -> Partida {
    var p = Partida(desde: try posicion(fen, linea: linea))
    for texto in jugadas.split(separator: " ") {
        guard p.jugar(try jugada(String(texto), linea: linea)) else {
            throw Falla(description: "línea \(linea): \(texto) no se puede jugar")
        }
    }
    return p
}

/// El repaso de una partida con los vistazos dados, o falla la prueba.
func repasoArmado(_ p: Partida, _ v: [Vistazo], humano: Bando, rival: String = "Pipo", linea: Int = #line) throws -> Repaso {
    guard let r = Repaso.armar(partida: p, vistazos: v, humano: humano, rival: rival) else {
        throw Falla(description: "línea \(linea): el repaso no se armó")
    }
    return r
}

// Las pruebas del repaso no usan el motor: los vistazos van escritos a mano, como los daría Stockfish.
func pruebasRepaso() {
    print("\nRepaso")

    func vistazo(_ mejor: String?, _ puntaje: Int, _ segunda: Int? = nil) -> Vistazo {
        Vistazo(mejor: mejor, puntaje: puntaje, segunda: segunda)
    }

    prueba("un vistazo sabe en cuántas jugadas hay mate") {
        try igual(vistazo("a1a8", 99_999).mateEn, 1)
        try igual(vistazo("a1a8", 99_997).mateEn, 3)
        try igual(vistazo("g8h8", -99_998).mateEn, -2)
        try igual(vistazo("e2e4", 35, 20).mateEn, nil)
    }

    prueba("una posición sin jugadas no se le pregunta al motor") {
        // Con mate, quien mueve ya perdió; con el rey ahogado, nadie gana.
        try igual(Vistazo.final(de: try posicion("R5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1")), vistazo(nil, -100_000))
        try igual(Vistazo.final(de: try posicion("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")), vistazo(nil, 0))
        try esperar(Vistazo.final(de: .inicial) == nil)
    }

    prueba("la probabilidad de ganar sale del puntaje") {
        try cerca(Repaso.gana(0), 0.5, 1e-9)
        try cerca(Repaso.gana(100) + Repaso.gana(-100), 1, 1e-9)
        try esperar(Repaso.gana(100) > 0.57 && Repaso.gana(100) < 0.62, "\(Repaso.gana(100))")
        try esperar(Repaso.gana(900) > 0.95)
        try igual(Repaso.gana(99_999), 1)
        try igual(Repaso.gana(-99_990), 0)
        // Un peón pesa mucho en una posición pareja y casi nada cuando ya se tiene una dama de ventaja.
        try esperar(Repaso.gana(100) - Repaso.gana(0) > 5 * (Repaso.gana(1000) - Repaso.gana(900)))
    }

    prueba("cuánto gana una captura, mirando solo esa casilla") {
        let p = try posicion("4k3/8/3p4/4p3/8/5N2/8/3QK3 w - - 0 1")
        // El peón de e5 está defendido por el de d6: el caballo se pierde a cambio.
        try igual(p.ganancia(de: try jugada("f3e5")), -2)
        // El de d6 no lo defiende nadie.
        try igual(p.ganancia(de: try jugada("d1d6")), 1)
        try igual(p.ganancia(de: try jugada("f3d4")), 0)
    }

    prueba("el repaso no se arma si los vistazos no calzan con la partida") {
        let p = try partidaJugada("e2e4 e7e5")
        let v = vistazo("e2e4", 30, 20)
        try esperar(Repaso.armar(partida: p, vistazos: [v, v], humano: .blancas, rival: "Pipo") == nil)
        try esperar(Repaso.armar(partida: Partida(), vistazos: [v], humano: .blancas, rival: "Pipo") == nil)
        try esperar(Repaso.armar(partida: p, vistazos: [v, v, v], humano: .blancas, rival: "Pipo") != nil)
    }

    // Una partida corta en que las blancas entregan la dama por un peón: 1. e4 e5 2. Dh5 Cc6 3. Dxf7+ Rxf7.
    let regalada = "e2e4 e7e5 d1h5 b8c6 h5f7 e8f7"
    let vistazosDeLaRegalada = [
        vistazo("e2e4", 30, 25),       // las blancas juegan e4: la mejor
        vistazo("e7e5", -30, -35),     // las negras, e5: la mejor
        vistazo("g1f3", 30, 25),       // Dh5 no es la mejor, pero no regala nada
        vistazo("b8c6", 10, 0),        // Cc6: la mejor
        vistazo("g1f3", -10, -15),     // Dxf7+: la dama por un peón
        vistazo("e8f7", 800, -100),    // Rxf7: la mejor, y la única
        vistazo("g1f3", -800, -820),
    ]

    prueba("regalar la dama es un error grave, con su consejo") {
        let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .blancas)
        try igual(r.jugadas.map(\.calidad), [.mejor, .mejor, .buena, .mejor, .grave, .mejor])
        try igual(r.jugadas.map(\.bando), [.blancas, .negras, .blancas, .negras, .blancas, .negras])
        try igual(r.jugadas[4].frase, "Dejaste la dama donde Pipo la puede capturar. Era mejor Cf3.")
        try igual(r.jugadas[4].mejorAnotada, "Cf3")
        try igual(r.jugadas[4].mejor, try jugada("g1f3"))
        try esperar(r.jugadas[4].perdida > 0.4, "\(r.jugadas[4].perdida)")
        try igual(r.jugadas[5].frase, "Pipo capturó la dama que estaba sin defensa.")
        try igual(r.jugadas[2].frase, "Buena jugada.")
        try igual(r.jugadas[0].frase, "La mejor jugada que había.")
        try esperar(r.jugadas[0].mejor == nil && r.jugadas[0].perdida == 0)
        try igual(r.jugadas[1].frase, "Pipo jugó la mejor.")
    }

    prueba("la cuenta por tipo, la ventaja y los momentos salen de las jugadas") {
        let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .blancas)
        try igual(r.cuenta(.grave, de: .blancas), 1)
        try igual(r.cuenta(.mejor, de: .blancas), 1)
        try igual(r.cuenta(.buena, de: .blancas), 1)
        try igual(r.cuenta(.mejor, de: .negras), 3)
        try igual(Calidad.allCases.reduce(0) { $0 + r.cuenta($1, de: .blancas) + r.cuenta($1, de: .negras) }, 6)
        // Una ventaja más que las jugadas: la de antes de empezar y la que deja cada una.
        try igual(r.ventaja.count, 7)
        try cerca(r.ventaja[0], Repaso.gana(30), 1e-9)
        try esperar(r.ventaja[4] > 0.45 && r.ventaja[5] < 0.1, "\(r.ventaja)")
        // Los momentos: la mejor jugada propia y el error.
        try igual(r.momentos, [0, 4])
    }

    prueba("el mismo repaso, visto desde el otro bando") {
        let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .negras, rival: "Trasto")
        try igual(r.jugadas[4].frase, "Trasto dejó la dama donde la puedes capturar. Era mejor Cf3.")
        try igual(r.jugadas[5].frase, "Capturaste la dama que estaba sin defensa.")
        try igual(r.jugadas.map(\.calidad), [.mejor, .mejor, .buena, .mejor, .grave, .mejor])
        try esperar(r.ventaja[5] > 0.9, "\(r.ventaja)")
        try cerca(r.ventaja[0], 1 - Repaso.gana(30), 1e-9)
        // De sus tres jugadas, la que más mérito tuvo: capturar la dama.
        try igual(r.momentos, [5])
    }

    prueba("dejar pasar un mate en una es un error, aunque se siga ganando") {
        // Ta8 era mate; la torre se va a b1.
        let p = try partidaJugada("a1b1", desde: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
        let r = try repasoArmado(p, [vistazo("a1a8", 99_999, 600), vistazo("h7h6", -600, -650)], humano: .blancas)
        try igual(r.jugadas[0].calidad, .error)
        try igual(r.jugadas[0].frase, "Tenías jaque mate con Ta8#.")
        let suyo = try repasoArmado(p, [vistazo("a1a8", 99_999, 600), vistazo("h7h6", -600, -650)], humano: .negras)
        try igual(suyo.jugadas[0].frase, "Pipo tenía jaque mate con Ta8#.")
    }

    // El mate del loco: 1. f3 e5 2. g4 Dh4#. Ganan las negras.
    let loco = "f2f3 e7e5 g2g4 d8h4"
    let vistazosDelLoco = [
        vistazo("e2e4", 30, 25),
        vistazo("e7e5", 40, 30),
        vistazo("b1c3", -40, -50),
        vistazo("d8h4", 99_999, 300),
        vistazo(nil, -100_000),
    ]

    prueba("el jaque mate cierra el repaso: gana quien lo da") {
        let p = try partidaJugada(loco)
        try igual(p.final, .mate(ganador: .negras))
        let perdio = try repasoArmado(p, vistazosDelLoco, humano: .blancas)
        try igual(perdio.jugadas[2].calidad, .grave)
        try igual(perdio.jugadas[2].frase, "Con esto Pipo puede dar jaque mate. Era mejor Cc3.")
        try igual(perdio.jugadas[3].calidad, .mejor)
        try igual(perdio.jugadas[3].frase, "Jaque mate de Pipo.")
        try igual(perdio.ventaja[4], 0)
        try igual(perdio.momentos, [2])

        let gano = try repasoArmado(p, vistazosDelLoco, humano: .negras)
        try igual(gano.jugadas[3].frase, "¡Jaque mate!")
        try igual(gano.jugadas[2].frase, "Con esto puedes dar jaque mate. Era mejor Cc3.")
        try igual(gano.ventaja[4], 1)
        // Dar el mate es su mejor jugada.
        try igual(gano.momentos, [3])
    }

    prueba("dar mate es la mejor jugada aunque el motor prefiriera otro mate") {
        // El motor anuncia mate con otra jugada; la que se jugó también lo es.
        var v = vistazosDelLoco
        v[3] = vistazo("f8b4", 99_999, 99_999)
        let r = try repasoArmado(try partidaJugada(loco), v, humano: .negras)
        try igual(r.jugadas[3].calidad, .mejor)
        try igual(r.jugadas[3].perdida, 0)
        try igual(r.jugadas[3].frase, "¡Jaque mate!")
    }

    prueba("unas tablas valen la mitad para cada uno") {
        // La dama deja al rey negro sin jugadas y sin jaque: ahogado.
        let p = try partidaJugada("g1g6", desde: "7k/8/5K2/8/8/8/8/6Q1 w - - 0 1")
        try igual(p.final, .ahogado)
        let v = [vistazo("g1a1", 99_997, 99_995), vistazo(nil, 0)]
        let r = try repasoArmado(p, v, humano: .blancas)
        try igual(r.ventaja[1], 0.5)
        try igual(r.jugadas[0].calidad, .grave)
        try igual(r.jugadas[0].frase, "El rey de Pipo quedó sin jugadas y sin jaque: son tablas. Era mejor Da1.")
        let suyo = try repasoArmado(p, v, humano: .negras)
        try igual(suyo.ventaja[1], 0.5)
        try igual(suyo.jugadas[0].frase, "Tu rey quedó sin jugadas y sin jaque: son tablas.")
        // Si además había mate en una, eso es lo que se dice.
        let conMate = try repasoArmado(p, [vistazo("g1g7", 99_999, 99_997), vistazo(nil, 0)], humano: .blancas)
        try igual(conMate.jugadas[0].frase, "Tenías jaque mate con Dg7#.")
    }

    prueba("una jugada genial es la mejor, sin otra parecida y difícil de ver") {
        let p = try partidaJugada("g1f3")
        let genial = try repasoArmado(p, [vistazo("g1f3", 300, -200), vistazo("e7e5", -300, -320)], humano: .blancas)
        try igual(genial.jugadas[0].calidad, .genial)
        try igual(genial.jugadas[0].frase, "¡Qué jugada! Era la única así de buena, y la encontraste.")
        try esperar(genial.jugadas[0].merito > 0.4)
        let delRival = try repasoArmado(p, [vistazo("g1f3", 300, -200), vistazo("e7e5", -300, -320)], humano: .negras)
        try igual(delRival.jugadas[0].frase, "Pipo encontró la única jugada buena.")
        // Con otra jugada casi igual de buena, es solo la mejor.
        let comun = try repasoArmado(p, [vistazo("g1f3", 300, 250), vistazo("e7e5", -300, -320)], humano: .blancas)
        try igual(comun.jugadas[0].calidad, .mejor)
        // Si ni la mejor salvaba la partida, tampoco.
        let perdida = try repasoArmado(p, [vistazo("g1f3", -300, -900), vistazo("e7e5", 300, 280)], humano: .blancas)
        try igual(perdida.jugadas[0].calidad, .mejor)
    }

    prueba("capturar una pieza que se regala no es genial, por mucho que gane") {
        // La dama negra está sin defensa: capturarla es la mejor, pero se ve sola.
        let p = try partidaJugada("d1d5", desde: "4k3/8/8/3q4/8/8/8/3QK3 w - - 0 1")
        let r = try repasoArmado(p, [vistazo("d1d5", 900, 0), vistazo("e8e7", -900, -900)], humano: .blancas)
        try igual(r.jugadas[0].calidad, .mejor)
        try igual(r.jugadas[0].frase, "Capturaste la dama que estaba sin defensa.")
    }

    prueba("un cambio parejo no cuenta como regalo") {
        // 1. e4 d5 2. Ab5+ Ad7 3. Axd7+ Dxd7: alfil por alfil. El motor prefería capturar el peón y la cuenta bajó,
        // así que es un error; pero el alfil no se regaló, se cambió por otro, y la frase no puede decir que se dejó.
        let p = try partidaJugada("e2e4 d7d5 f1b5 c8d7 b5d7 d8d7")
        let v = [vistazo("e2e4", 30, 25), vistazo("e7e5", -30, -35), vistazo("e4d5", 80, 30), vistazo("c7c6", -20, -30),
                 vistazo("e4d5", 300, 280), vistazo("d8d7", -50, -350), vistazo("e4d5", 50, 20)]
        let r = try repasoArmado(p, v, humano: .blancas)
        try igual(r.jugadas[4].calidad, .error)
        try igual(r.jugadas[4].frase, "Podías capturar un peón con exd5.")
        // Sin nada a cambio, la misma caída sí es un regalo: 3. Aa6 deja el alfil donde el peón lo captura.
        let q = try partidaJugada("e2e4 d7d5 f1b5 c8d7 b5a6 b7a6")
        var w = v
        w[5] = vistazo("b7a6", -50, -350)
        let regalo = try repasoArmado(q, w, humano: .blancas)
        try igual(regalo.jugadas[4].calidad, .error)
        try igual(regalo.jugadas[4].frase, "Dejaste el alfil donde Pipo lo puede capturar. Era mejor exd5.")
    }

    prueba("los momentos son pocos: la mejor jugada propia y dos errores con consejos distintos") {
        func hecha(_ i: Int, _ c: Calidad, perdida: Double = 0, merito: Double = 0, consejo: String? = nil) -> Repasada {
            Repasada(indice: i, bando: i % 2 == 0 ? .blancas : .negras, jugada: Jugada(uci: "e2e4")!, anotada: "e4", calidad: c,
                     perdida: perdida, merito: merito, mejor: nil, mejorAnotada: consejo, frase: "")
        }
        let jugadas = [
            hecha(0, .mejor, merito: 0.1), hecha(1, .grave, perdida: 0.9, consejo: "Dxf2"),
            hecha(2, .error, perdida: 0.2, consejo: "Dxf2"), hecha(3, .buena),
            hecha(4, .grave, perdida: 0.5, consejo: "Dxf2"), hecha(5, .buena),
            hecha(6, .genial, merito: 0.05), hecha(7, .buena),
            hecha(8, .error, perdida: 0.25, consejo: "Te1"), hecha(9, .buena),
            hecha(10, .grave, perdida: 0.35, consejo: "Cc3"), hecha(11, .buena),
            hecha(12, .mejor, merito: 0.6),
        ]
        let ventaja = Array(repeating: 0.5, count: jugadas.count + 1)
        // La genial le gana a una "mejor" con más mérito. De los errores quedan los dos más caros con consejos distintos:
        // el de la jugada 3 repite el consejo de la 5 y el de la 9 costó menos que el de la 11.
        try igual(Repaso(humano: .blancas, jugadas: jugadas, ventaja: ventaja).momentos, [4, 6, 10])
        // Los errores del rival no son momentos de la persona, y sin jugadas buenas propias queda solo su error.
        try igual(Repaso(humano: .negras, jugadas: jugadas, ventaja: ventaja).momentos, [1])
        try igual(Repaso(humano: .blancas, jugadas: [hecha(0, .buena), hecha(1, .buena)], ventaja: [0.5, 0.5, 0.5]).momentos, [])
        // Cada momento sabe cuál es, de cuántos, y si es la mejor jugada o un error.
        let r = Repaso(humano: .blancas, jugadas: jugadas, ventaja: ventaja)
        try esperar(r.momento(en: 4).map { $0.numero == 1 && $0.de == 3 && !$0.acierto } == true)
        try esperar(r.momento(en: 6).map { $0.numero == 2 && $0.de == 3 && $0.acierto } == true)
        try esperar(r.momento(en: 5) == nil)
        // El botón va al momento que sigue y, después del último, vuelve al primero.
        try igual(r.momentoSiguiente(a: 0), 4)
        try igual(r.momentoSiguiente(a: 4), 6)
        try igual(r.momentoSiguiente(a: 10), 4)
        try igual(r.momentoSiguiente(a: 12), 4)
        // Con un solo momento, desde él no hay a dónde ir; desde otra jugada, sí.
        let uno = Repaso(humano: .negras, jugadas: jugadas, ventaja: ventaja)
        try igual(uno.momentoSiguiente(a: 1), nil)
        try igual(uno.momentoSiguiente(a: 5), 1)
        try igual(Repaso(humano: .blancas, jugadas: [hecha(0, .buena)], ventaja: [0.5, 0.5]).momentoSiguiente(a: 0), nil)
    }

    prueba("las columnas de la gráfica caen en puntos enteros y el clic encuentra la suya") {
        let ancho: CGFloat = 252
        for n in [1, 7, 79, 80, 139, 252, 300] {
            try igual(Columnas.borde(0, de: n, ancho: ancho), 0)
            try igual(Columnas.borde(n, de: n, ancho: ancho), ancho)
            for i in 0..<n {
                let a = Columnas.borde(i, de: n, ancho: ancho), b = Columnas.borde(i + 1, de: n, ancho: ancho)
                try esperar(a == a.rounded() && b >= a, "columna \(i) de \(n)")
                // Con más jugadas que puntos de ancho, algunas columnas no ocupan lugar: esas no se pueden tocar.
                guard b > a else { continue }
                try igual(Columnas.indice(en: a, de: n, ancho: ancho), i)
                try igual(Columnas.indice(en: (a + b) / 2, de: n, ancho: ancho), i)
                try igual(Columnas.indice(en: b - 0.01, de: n, ancho: ancho), i)
            }
            try igual(Columnas.indice(en: -5, de: n, ancho: ancho), 0)
            try igual(Columnas.indice(en: ancho + 5, de: n, ancho: ancho), n - 1)
        }
        try esperar(Columnas.indice(en: 10, de: 0, ancho: ancho) == nil)
        try esperar(Columnas.indice(en: 10, de: 5, ancho: 0) == nil)
    }

    // MARK: Las piezas que se deslizan

    /// Comprueba que las fichas de cada posición son exactamente sus piezas, sin repetir identidad.
    func calzan(_ p: Partida, linea: Int = #line) throws -> [[Ficha]] {
        let todas = Ficha.recorrido(de: p)
        try igual(todas.count, p.posiciones.count, linea: linea)
        for (fichas, posicion) in zip(todas, p.posiciones) {
            try igual(Set(fichas.map(\.id)).count, fichas.count, linea: linea)
            try igual(fichas.count, (0..<64).filter { posicion[Casilla($0)] != nil }.count, linea: linea)
            for f in fichas { try igual(posicion[f.casilla], f.pieza, linea: linea) }
        }
        return todas
    }
    func ficha(en nombre: String, _ fichas: [Ficha], linea: Int = #line) throws -> Ficha {
        let c = try casilla(nombre, linea: linea)
        guard let f = fichas.first(where: { $0.casilla == c }) else { throw Falla(description: "línea \(linea): no hay pieza en \(nombre)") }
        return f
    }

    prueba("cada pieza es la misma de principio a fin: se mueve, captura y se enroca sin cambiar de identidad") {
        // 1. e4 d5 2. exd5 Cf6 3. Cf3 Cxd5 4. Ac4 e6 5. O-O
        let p = try partidaJugada("e2e4 d7d5 e4d5 g8f6 g1f3 f6d5 f1c4 e7e6 e1g1")
        let f = try calzan(p)
        try igual(f[0].count, 32)
        // El peón de e2 es el mismo en e4 y en d5, y ahí lo capturan.
        let peon = try ficha(en: "e2", f[0]).id, peonNegro = try ficha(en: "d7", f[0]).id
        try igual(try ficha(en: "e4", f[1]).id, peon)
        try igual(try ficha(en: "d5", f[3]).id, peon)
        try esperar(!f[3].contains { $0.id == peonNegro } && f[2].contains { $0.id == peonNegro })
        let caballo = try ficha(en: "g8", f[0]).id
        try igual(try ficha(en: "d5", f[6]).id, caballo)
        try esperar(!f[6].contains { $0.id == peon })
        try igual(f[6].count, 30)
        // En el enroque se mueven dos piezas, y son las mismas de antes.
        let rey = try ficha(en: "e1", f[0]).id, torre = try ficha(en: "h1", f[0]).id
        try igual(try ficha(en: "g1", f[9]).id, rey)
        try igual(try ficha(en: "f1", f[9]).id, torre)
        // Las que no se movieron siguen con su identidad en su casilla.
        try igual(try ficha(en: "a1", f[9]), try ficha(en: "a1", f[0]))
    }

    prueba("al paso se va el peón de al lado, y el que corona sigue siendo el mismo con otra figura") {
        let alPaso = try calzan(try partidaJugada("e2e4 d4e3", desde: "4k3/8/8/8/3p4/8/4P3/4K3 w - - 0 1"))
        let blanco = try ficha(en: "e2", alPaso[0]).id, negro = try ficha(en: "d4", alPaso[0]).id
        try igual(try ficha(en: "e3", alPaso[2]).id, negro)
        try esperar(!alPaso[2].contains { $0.id == blanco })
        try igual(alPaso[2].count, 3)

        let corona = try calzan(try partidaJugada("a7a8q", desde: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1"))
        let peon = try ficha(en: "a7", corona[0])
        let dama = try ficha(en: "a8", corona[1])
        try igual(dama.id, peon.id)
        try igual(dama.pieza, Pieza(bando: .blancas, tipo: .dama))
    }

    prueba("el repaso trae las piezas de cada posición, una lista más que las jugadas") {
        let p = try partidaJugada(regalada)
        let r = try repasoArmado(p, vistazosDeLaRegalada, humano: .blancas)
        try igual(r.fichas, Ficha.recorrido(de: p))
        try igual(r.fichas.count, r.jugadas.count + 1)
    }

    prueba("el tablero llega a una jugada con un solo movimiento si es vecina, y con dos si está lejos") {
        // Ya la muestra: no hay nada que mover.
        try igual(Repaso.camino(desde: 5, a: 4), [])
        // La que sigue se hace; la anterior se alcanza deshaciendo la de ahora.
        try igual(Repaso.camino(desde: 4, a: 4), [5])
        try igual(Repaso.camino(desde: 6, a: 4), [5])
        try igual(Repaso.camino(desde: 0, a: 0), [1])
        // De lejos: primero como estaba justo antes, después la jugada.
        try igual(Repaso.camino(desde: 20, a: 4), [4, 5])
        try igual(Repaso.camino(desde: 0, a: 4), [4, 5])
        try igual(Repaso.camino(desde: 7, a: 4), [4, 5])
    }

    // MARK: Los globos

    func textos(_ r: Repasada) -> [String] { r.notas.map { "\($0.casilla.nombre) \($0.texto)" } }

    prueba("un regalo lleva dos globos: la pieza que quedó sin defensa, con quién la captura, y dónde convenía jugar") {
        let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .blancas)
        let regalo = r.jugadas[4]
        try igual(textos(regalo), ["f7 Sin defensa", "f3 Mejor aquí"])
        try igual(regalo.notas.map(\.tono), [.peligro, .idea])
        // La flecha roja es la captura del rey; la dorada, la jugada que era mejor.
        try igual(regalo.notas[0].flecha, try jugada("e8f7"))
        try igual(regalo.notas[1].flecha, try jugada("g1f3"))
        // La dama dio jaque al capturar: el rey negro lleva su disco.
        try igual(regalo.jaque, try casilla("e8"))
        try igual(textos(r.jugadas[5]), ["f7 Capturó tu dama"])
        try igual(r.jugadas[5].jaque, nil)
        // Visto desde el otro lado, el globo habla de lo que capturó la persona.
        let suyo = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .negras, rival: "Trasto")
        try igual(textos(suyo.jugadas[5]), ["f7 Capturaste la dama"])
        try igual(textos(suyo.jugadas[4]), ["f7 Sin defensa", "f3 Mejor aquí"])
    }

    prueba("al principio de la partida los globos enseñan la apertura, y una jugada tranquila no lleva ninguno") {
        let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .blancas)
        try igual(textos(r.jugadas[0]), ["e4 Peón al centro"])
        try igual(textos(r.jugadas[1]), ["e5 Peón al centro"])
        try igual(textos(r.jugadas[3]), ["c6 Sale a jugar"])
        // Dh5 no captura, no da jaque ni deja nada que valga una pieza en peligro.
        try igual(textos(r.jugadas[2]), [])
        try esperar(r.jugadas.allSatisfy { $0.notas.allSatisfy { $0.tono == .dato } || $0.calidad.floja })
    }

    prueba("el mate lleva dos globos: quién ataca al rey y que el rey no tiene salida") {
        let p = try partidaJugada(loco)
        let perdio = try repasoArmado(p, vistazosDelLoco, humano: .blancas)
        try igual(textos(perdio.jugadas[3]), ["h4 Ataca al rey", "e1 Jaque mate: sin salida"])
        // Si el mate lo recibe la persona, el globo de su rey va en rojo.
        try igual(perdio.jugadas[3].notas.map(\.tono), [.dato, .peligro])
        try igual(perdio.jugadas[3].jaque, try casilla("e1"))
        // La jugada que lo permitió: con qué pieza llega el mate y qué convenía.
        try igual(textos(perdio.jugadas[2]), ["d8 Da mate con esta", "c3 Mejor aquí"])
        try igual(perdio.jugadas[2].notas[0].flecha, try jugada("d8h4"))
        try igual(perdio.jugadas[2].notas[0].tono, .peligro)

        let gano = try repasoArmado(p, vistazosDelLoco, humano: .negras)
        try igual(gano.jugadas[3].notas.map(\.tono), [.dato, .dato])
        try igual(textos(gano.jugadas[2]), ["d8 Das mate con esta", "c3 Mejor aquí"])
    }

    prueba("un mate que se dejó pasar lleva el globo donde era") {
        let p = try partidaJugada("a1b1", desde: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
        let r = try repasoArmado(p, [vistazo("a1a8", 99_999, 600), vistazo("h7h6", -600, -650)], humano: .blancas)
        try igual(textos(r.jugadas[0]), ["a8 Aquí era jaque mate"])
        try igual(r.jugadas[0].notas[0].tono, .idea)
        try igual(r.jugadas[0].notas[0].flecha, try jugada("a1a8"))
    }

    prueba("enrocar, coronar, dar jaque y amenazar una pieza llevan cada uno su globo") {
        func unaJugada(_ uci: String, desde fen: String, linea: Int = #line) throws -> Repasada {
            let p = try partidaJugada(uci, desde: fen, linea: linea)
            return try repasoArmado(p, [vistazo(uci, 50, 40), vistazo(nil, -50)], humano: .blancas, linea: linea).jugadas[0]
        }
        try igual(textos(try unaJugada("e1g1", desde: "r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1")), ["g1 Rey protegido"])
        try igual(textos(try unaJugada("a7a8q", desde: "7k/P7/8/8/8/8/8/4K3 w - - 0 1")), ["a8 Nueva dama", "h8 Jaque"])
        try igual(textos(try unaJugada("a7a8n", desde: "7k/P7/8/8/8/8/8/4K3 w - - 0 1")), ["a8 Nuevo caballo"])
        try igual(textos(try unaJugada("a6a7", desde: "7k/8/P7/8/8/8/8/4K3 w - - 0 1")), ["a7 A un paso de coronar"])
        // El caballo da jaque y, de paso, deja a la torre para capturarla: las dos cosas se muestran.
        try igual(textos(try unaJugada("e5f7", desde: "3r3k/8/8/4N3/8/8/8/4K3 w - - 0 1")), ["h8 Jaque", "d8 Queda en peligro"])
        // La torre atacada por el alfil se va a una casilla segura.
        try igual(textos(try unaJugada("a1a7", desde: "4k3/8/8/8/8/8/1b6/R3K3 w - - 0 1")), ["a7 A salvo"])
        // El peón tapa el ataque del alfil sobre la torre, que no se movió pero ya no corre peligro, y de paso ataca al alfil.
        try igual(textos(try unaJugada("c2c3", desde: "4k3/8/8/8/3b4/8/2P5/R3K3 w - - 0 1")),
                  ["d4 Queda en peligro", "a1 Ya no corre peligro"])
    }

    prueba("nunca hay más de tres globos, ni dos en la misma casilla") {
        // Un mate en una que además se capturaba con otra pieza: la idea se queda con la casilla.
        let p = try partidaJugada("a1b1", desde: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
        let r = try repasoArmado(p, [vistazo("a1a8", 99_999, 600), vistazo("h7h6", -600, -650)], humano: .blancas)
        for jugada in r.jugadas {
            try esperar(jugada.notas.count <= Frases.maximoDeNotas)
            try igual(Set(jugada.notas.map(\.casilla)).count, jugada.notas.count)
        }
    }

    // MARK: Dónde va cada globo

    // Los lados que puede tener el tablero son múltiplos de 8; con 568 la casilla mide un número impar de puntos.
    let lados: [CGFloat] = [560, 568, 720]
    /// Lo que se le pide a todo reparto: cada globo dentro del tablero, con su cola tocando su casilla.
    func bienPuesto(_ p: Globos.Puesto, en c: Casilla, lado: CGFloat, abajo: Bando, linea: Int = #line) throws {
        let tablero = CGRect(x: 0, y: 0, width: lado, height: lado)
        try esperar(tablero.contains(p.caja), "\(c.nombre): la caja \(p.caja) se sale", linea: linea)
        try esperar(Tablero.rect(c, lado: lado, abajo: abajo).contains(p.punta), "\(c.nombre): la cola no toca su casilla", linea: linea)
        try igual(p.caja.height, Globos.alto, linea: linea)
        try esperar(p.caja.minX == p.caja.minX.rounded() && p.caja.minY == p.caja.minY.rounded(), "\(c.nombre): caja en medio píxel", linea: linea)
        if p.lado == .encima || p.lado == .debajo {
            try esperar(p.punta.x >= p.caja.minX + Globos.esquina && p.punta.x <= p.caja.maxX - Globos.esquina,
                        "\(c.nombre): la cola sale por una esquina", linea: linea)
        } else {
            try esperar(p.punta.y > p.caja.minY && p.punta.y < p.caja.maxY, "\(c.nombre): la cola no sale del costado", linea: linea)
        }
    }

    prueba("un globo va encima de su pieza y centrado, si ahí no tapa nada") {
        for lado in lados {
            for abajo in [Bando.blancas, .negras] {
                let c = try casilla("e4")
                let p = Globos.colocar([(c, 80)], lado: lado, abajo: abajo)
                try igual(p.count, 1)
                try igual(p[0].lado, .encima)
                // Centrado en un punto entero: con una casilla impar, medio punto al lado del centro.
                try igual(p[0].caja.midX, Tablero.rect(c, lado: lado, abajo: abajo).midX.rounded())
                try igual(p[0].caja.width, 80)
                try bienPuesto(p[0], en: c, lado: lado, abajo: abajo)
            }
        }
    }

    prueba("si encima tapa una pieza, el globo va debajo; y si también ahí, al costado") {
        let e4 = try casilla("e4"), e5 = try casilla("e5"), e3 = try casilla("e3")
        try igual(Globos.colocar([(e4, 80)], lado: 560, abajo: .blancas, ocupadas: [e4, e5])[0].lado, .debajo)
        let costado = Globos.colocar([(e4, 80)], lado: 560, abajo: .blancas, ocupadas: [e4, e5, e3])[0]
        try esperar(costado.lado == .izquierda || costado.lado == .derecha, "\(costado.lado)")
        try bienPuesto(costado, en: e4, lado: 560, abajo: .blancas)
        // En la última fila no hay lugar encima: va debajo, o al costado si debajo hay una pieza.
        let e8 = try casilla("e8"), e7 = try casilla("e7")
        try igual(Globos.colocar([(e8, 60)], lado: 560, abajo: .blancas, ocupadas: [e8])[0].lado, .debajo)
        let rey = Globos.colocar([(e8, 60)], lado: 560, abajo: .blancas, ocupadas: [e8, e7])[0]
        try esperar(rey.lado == .izquierda || rey.lado == .derecha, "\(rey.lado)")
        // Con el tablero dado vuelta, la última fila es la primera: e1 queda arriba.
        try esperar(Globos.colocar([(try casilla("e1"), 60)], lado: 560, abajo: .negras)[0].lado != .encima)
    }

    prueba("un globo no tapa la insignia ni otra pieza de la que se habla") {
        let e4 = try casilla("e4"), e5 = try casilla("e5")
        // Encima de e4 quedaría sobre e5, que lleva su propio globo.
        let p = Globos.colocar([(e4, 80), (e5, 80)], lado: 560, abajo: .blancas, ocupadas: [e4, e5])
        let r5 = Tablero.rect(e5, lado: 560, abajo: .blancas)
        try esperar(!p[0].caja.intersects(r5.insetBy(dx: 2, dy: 2)), "\(p[0].caja)")
        try esperar(!p[0].marco.intersects(p[1].marco))
        // La insignia va en la esquina de arriba a la derecha de la casilla: el globo de la casilla de abajo la esquiva.
        let insignia = CGRect(x: r5.maxX - 28, y: r5.minY + 3, width: 25, height: 25)
        let q = Globos.colocar([(e5, 80)], lado: 560, abajo: .blancas, despejar: [insignia])
        try esperar(!q[0].caja.intersects(insignia))
    }

    prueba("un globo no queda sobre el trazo de una flecha, ni la suya ni otra") {
        for lado in lados {
            for abajo in [Bando.blancas, .negras] {
                // La flecha llega a g4 desde arriba, desde f6, y otra cruza de h1 a e4.
                let flechas = [try jugada("f6g4"), try jugada("h1e4")]
                let p = Globos.colocar([(try casilla("g4"), 82), (try casilla("f2"), 110)], lado: lado, abajo: abajo, flechas: flechas)
                for (puesto, nombre) in zip(p, ["g4", "f2"]) {
                    try bienPuesto(puesto, en: try casilla(nombre), lado: lado, abajo: abajo)
                    for flecha in flechas {
                        let pisa = Globos.trazo(flecha, lado: lado, abajo: abajo).contains { puesto.caja.insetBy(dx: -4, dy: -4).contains($0) }
                        try esperar(!pisa, "el globo de \(nombre) pisa la flecha \(flecha.uci) con el tablero de \(lado)")
                    }
                }
            }
        }
    }

    prueba("si la jugada mejor llegaba a la misma casilla con otra pieza, el globo va sobre esa pieza") {
        // El peón avanza a b4, donde convenía poner el caballo.
        let p = try partidaJugada("b3b4", desde: "4k3/8/8/8/8/1P6/2N5/4K3 w - - 0 1")
        let r = try repasoArmado(p, [vistazo("c2b4", 300, 100), vistazo("e8d7", -120, -150)], humano: .blancas)
        try esperar(r.jugadas[0].calidad.floja, r.jugadas[0].calidad.nombre)
        try igual(textos(r.jugadas[0]), ["c2 Mejor con esta"])
        try igual(r.jugadas[0].notas[0].flecha, try jugada("c2b4"))
        // Lo mismo con una captura: la torre captura el peón que convenía capturar con el caballo.
        let captura = try partidaJugada("b1b4", desde: "4k3/8/8/8/1p6/8/2N5/1R2K3 w - - 0 1")
        let c = try repasoArmado(captura, [vistazo("c2b4", 300, 100), vistazo("e8d7", -120, -150)], humano: .blancas)
        try igual(c.jugadas[0].frase, "Podías capturar un peón con Cxb4.")
        try igual(textos(c.jugadas[0]), ["c2 Mejor capturar con esta"])
        // Y si la torre queda regalada en esa casilla, salen las dos cosas: el peligro y con qué pieza convenía.
        let regalo = try partidaJugada("b1b4", desde: "4k3/8/8/2p5/1p6/8/2N5/1R2K3 w - - 0 1")
        let g = try repasoArmado(regalo, [vistazo("c2b4", 300, 100), vistazo("c5b4", 120, -150)], humano: .blancas)
        try igual(g.jugadas[0].frase, "Dejaste la torre donde Pipo la puede capturar. Era mejor Cxb4.")
        try igual(textos(g.jugadas[0]), ["b4 En peligro", "c2 Mejor con esta"])
        try igual(g.jugadas[0].notas.map(\.flecha), [try jugada("c5b4"), try jugada("c2b4")])
    }

    prueba("en las esquinas y los bordes el globo cabe entero y la cola sigue tocando su pieza") {
        for lado in lados {
            for abajo in [Bando.blancas, .negras] {
                for nombre in ["a1", "h1", "a8", "h8", "a4", "h5", "d1", "e8"] {
                    for ancho in [44, 96, 140, 178] as [CGFloat] {
                        let c = try casilla(nombre)
                        try bienPuesto(Globos.colocar([(c, ancho)], lado: lado, abajo: abajo)[0], en: c, lado: lado, abajo: abajo)
                    }
                }
            }
        }
    }

    prueba("tres globos cualesquiera caben sin montarse, también en casillas vecinas") {
        // Un sorteo repetible: tres casillas distintas, anchos como los de las frases y la mitad del tablero con piezas.
        var semilla: UInt64 = 2026
        func azar(_ n: Int) -> Int {
            semilla = semilla &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((semilla >> 33) % UInt64(n))
        }
        var montados = 0
        for vuelta in 0..<3000 {
            let lado = lados[vuelta % lados.count], abajo: Bando = vuelta % 2 == 0 ? .blancas : .negras
            var casillas: [Casilla] = []
            // Una de cada tres vueltas, las tres casillas van pegadas: el caso más apretado.
            if vuelta % 3 == 0 {
                let columna = azar(6), fila = azar(8)
                casillas = (0..<3).map { Casilla(columna: columna + $0, fila: fila) }
            } else {
                while casillas.count < 3 {
                    let c = Casilla(azar(64))
                    if !casillas.contains(c) { casillas.append(c) }
                }
            }
            let ocupadas = Set((0..<28).map { _ in Casilla(azar(64)) }).union(casillas)
            let pedidos = casillas.map { (casilla: $0, ancho: CGFloat(52 + azar(120))) }
            let puestos = Globos.colocar(pedidos, lado: lado, abajo: abajo, ocupadas: ocupadas)
            try igual(puestos.count, 3)
            for (p, c) in zip(puestos, casillas) { try bienPuesto(p, en: c, lado: lado, abajo: abajo) }
            for a in 0..<3 {
                for b in (a + 1)..<3 where puestos[a].marco.intersects(puestos[b].marco) {
                    montados += 1
                    print("        vuelta \(vuelta), lado \(lado), \(abajo): \(zip(casillas, pedidos).map { "\($0.nombre) \($1.ancho)" }) -> \(puestos.map { "\($0.lado) \($0.caja)" })")
                }
            }
        }
        try igual(montados, 0)
    }

    prueba("los globos se entregan en el orden en que se pidieron, pruebe el orden que pruebe") {
        let pedidos: [(casilla: Casilla, ancho: CGFloat)] = [(try casilla("b8"), 150), (try casilla("a8"), 150), (try casilla("c8"), 150)]
        let puestos = Globos.colocar(pedidos, lado: 560, abajo: .blancas, ocupadas: Set(pedidos.map(\.casilla)))
        for (p, pedido) in zip(puestos, pedidos) { try bienPuesto(p, en: pedido.casilla, lado: 560, abajo: .blancas) }
        for a in 0..<3 {
            for b in (a + 1)..<3 { try esperar(!puestos[a].marco.intersects(puestos[b].marco), "\(a) y \(b) se montan") }
        }
    }

    // MARK: Los porqués

    prueba("cada letrero trae su porqué: frases cortas, enteras y sin rayas") {
        for humano in [Bando.blancas, .negras] {
            let r = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: humano)
            for j in r.jugadas {
                for n in j.notas {
                    try esperar(n.porque.count >= 20 && n.porque.count <= 260, "\(j.anotada) \(n.texto): \(n.porque)")
                    try esperar(n.porque.hasSuffix("."), n.porque)
                    try esperar(!n.porque.contains("—") && !n.porque.contains("–") && !n.porque.contains("“"), n.porque)
                    try esperar(!n.porque.lowercased().contains("criterio") && !n.porque.lowercased().contains("sentido"), n.porque)
                }
            }
        }
        // El regalo: quién captura la dama y por qué se pierde; y la otra jugada, comparada con la que se hizo.
        let regalo = try repasoArmado(try partidaJugada(regalada), vistazosDeLaRegalada, humano: .blancas).jugadas[4]
        try igual(regalo.notas[0].porque, "El rey de e8 la puede capturar y ninguna pieza la defiende: se pierde sin recibir nada a cambio.")
        try igual(regalo.notas[1].porque, "Al principio conviene sacar caballos y alfiles: en su casilla de inicio no hacen nada. "
            + "La que se jugó deja la dama donde la capturan.")
    }

    prueba("una jugada que prepara un mate lo dice, y avisa si el mate aguanta la captura que tienta") {
        // 1. d4 f6 2. Af4 g5: el alfil está atacado, pero e4 abre el paso de la dama a h5.
        let p = try posicion("rnbqkbnr/ppppp2p/5p2/6p1/3P1B2/8/PPP1PPPP/RN1QKBNR w KQkq - 0 3")
        try igual(Frases.porQueConviene(try jugada("e2e4"), en: p, indice: 4),
                  ["Prepara un jaque mate: si nadie lo evita, la jugada que sigue es Dh5. Y si capturan el alfil, el mate sigue ahí."])
        // Retirar el alfil no amenaza nada, pero lo salva.
        try igual(Frases.porQueConviene(try jugada("f4g3"), en: p, indice: 4), ["Saca el alfil del peligro: donde está, lo pueden capturar."])
        // Y defenderlo con un peón no alcanza: el que ataca vale menos.
        try igual(Frases.porQuePeligra(try jugada("g5f4"), en: p.mover(try jugada("g2g3"))),
                  "El peón de g5 lo puede capturar. Está defendido, pero el peón vale menos que el alfil: en ese cambio se sale perdiendo.")
    }

    prueba("capturar, enrocar y abrir la partida tienen cada uno su razón; si no se ve ninguna, se dice") {
        let solo = try posicion("4k3/8/8/4n3/8/5N2/8/4K3 w - - 0 1")
        try igual(Frases.porQueConviene(try jugada("f3e5"), en: solo, indice: 40).first, "Captura un caballo que está sin defensa: se gana sin entregar nada.")
        let dama = try posicion("4k3/8/3p4/4q3/8/5N2/8/6K1 w - - 0 1")
        try igual(Frases.porQueConviene(try jugada("f3e5"), en: dama, indice: 40).first,
                  "Captura la dama con un caballo, que vale menos: aunque después lo recapturen, se sale ganando.")
        let cambio = try partidaJugada("e2e4 d7d5").actual
        try igual(Frases.porQueConviene(try jugada("e4d5"), en: cambio, indice: 2), ["Cambia peón por peón: un cambio parejo."])
        let enroque = try posicion("r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1")
        try igual(Frases.porQueConviene(try jugada("e1g1"), en: enroque, indice: 12).first,
                  "Es el enroque: el rey queda protegido detrás de sus peones y la torre sale hacia el centro.")
        try igual(Frases.porQueConviene(try jugada("e2e4"), en: .inicial, indice: 0),
                  ["Los peones del centro ganan espacio y abren camino al alfil y a la dama."])
        try igual(Frases.porQueConviene(try jugada("g1f3"), en: .inicial, indice: 0),
                  ["Al principio conviene sacar caballos y alfiles: en su casilla de inicio no hacen nada."])
        // Una jugada tranquila, ya pasada la apertura: en el tablero no se ve por qué, y eso es lo que se dice.
        try igual(Frases.porQueConviene(try jugada("a2a3"), en: .inicial, indice: 30), [Frases.porQueElMotor])
    }

    prueba("pasar el turno deja el tablero igual y le da la jugada al otro") {
        let p = try partidaJugada("e2e4").actual
        let q = p.pasando()
        try igual(q.turno, .blancas)
        try igual(q.legales().count, 30)
        try igual((0..<64).allSatisfy { p[Casilla($0)] == q[Casilla($0)] }, true)
    }

    prueba("el recuadro de un porqué cabe en el tablero, queda junto a su letrero y no tapa la pieza") {
        let tamano = CGSize(width: 236, height: 76)
        for lado in lados {
            for nombre in ["a1", "a8", "h1", "h8", "e4", "d5", "b7", "g2", "e8", "e1", "a4", "h5"] {
                let c = try casilla(nombre)
                let puesto = Globos.colocar([(c, 80)], lado: lado, abajo: .blancas)[0]
                let pieza = Tablero.rect(c, lado: lado, abajo: .blancas)
                let r = Globos.recuadro(de: puesto, tamano: tamano, lado: lado, evitar: [pieza])
                try esperar(CGRect(x: 0, y: 0, width: lado, height: lado).contains(r), "\(nombre) a \(lado): se sale")
                try esperar(!r.intersects(puesto.caja), "\(nombre) a \(lado): tapa su letrero")
                try esperar(!r.intersects(pieza), "\(nombre) a \(lado): tapa la pieza")
                try igual(r.size, tamano)
                try igual(r.minX, r.minX.rounded())
                try igual(r.minY, r.minY.rounded())
            }
        }
        // Con el letrero encima de su pieza y lugar de sobra, el recuadro va más arriba todavía.
        let puesto = Globos.colocar([(try casilla("e4"), 80)], lado: 560, abajo: .blancas)[0]
        let r = Globos.recuadro(de: puesto, tamano: tamano, lado: 560)
        try esperar(r.maxY <= puesto.caja.minY)
        // Y si ahí taparía algo que conviene ver, se va a un costado.
        let alLado = Globos.recuadro(de: puesto, tamano: tamano, lado: 560, evitar: [r])
        try esperar(!alLado.intersects(r) && !alLado.intersects(puesto.caja))
    }
}
