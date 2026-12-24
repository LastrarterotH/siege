import Foundation

/// Dónde está Stockfish para las pruebas: el del proyecto o el de Homebrew.
func rutaDelMotor() -> URL? {
    let candidatas = ["Recursos/Motor/stockfish", "/opt/homebrew/opt/stockfish/bin/stockfish", "/usr/local/bin/stockfish"]
    return candidatas.map { URL(fileURLWithPath: $0) }.first { FileManager.default.isExecutableFile(atPath: $0.path) }
}

/// Las jugadas legales de una posición según Stockfish ("go perft 1" las lista una por línea).
func legalesSegunStockfish(_ motor: Motor, jugadas: [String], desde fen: String = Posicion.fenInicial) throws -> Set<String> {
    let base = fen == Posicion.fenInicial ? "startpos" : "fen \(fen)"
    motor.enviar("position \(base)" + (jugadas.isEmpty ? "" : " moves " + jugadas.joined(separator: " ")))
    motor.enviar("go perft 1")
    var encontradas = Set<String>()
    for linea in try motor.esperar("Nodes searched", plazo: 10) {
        let partes = linea.split(separator: ":")
        if partes.count == 2, Jugada(uci: String(partes[0])) != nil { encontradas.insert(String(partes[0])) }
    }
    return encontradas
}

/// El FEN de la posición según Stockfish (lo muestra el comando "d").
func fenSegunStockfish(_ motor: Motor, jugadas: [String], desde fen: String = Posicion.fenInicial) throws -> String {
    let base = fen == Posicion.fenInicial ? "startpos" : "fen \(fen)"
    motor.enviar("position \(base)" + (jugadas.isEmpty ? "" : " moves " + jugadas.joined(separator: " ")))
    motor.enviar("d")
    let lineas = try motor.esperar("Checkers", plazo: 10)
    guard let linea = lineas.first(where: { $0.hasPrefix("Fen: ") }) else { throw Falla(description: "Stockfish no mostró el FEN") }
    return String(linea.dropFirst(5))
}

func pruebasNiveles() {
    print("\nNiveles y sorteo")

    prueba("hay ocho niveles numerados del 1 al 8") {
        try igual(Nivel.todos.map(\.numero), Array(1...8))
        try igual(Nivel.numero(0).numero, 1)
        try igual(Nivel.numero(99).numero, 8)
        try igual(Nivel.numero(Nivel.porDefecto).numero, Nivel.porDefecto)
    }

    prueba("el sorteo prefiere la mejor y la temperatura lo afloja") {
        let c = [Candidata(jugada: "a", puntaje: 50), Candidata(jugada: "b", puntaje: -50), Candidata(jugada: "c", puntaje: -850)]
        let frio = Sorteo.probabilidades(c, temperatura: 20)
        let tibio = Sorteo.probabilidades(c, temperatura: 200)
        try cerca(frio.reduce(0, +), 1, 1e-9)
        try cerca(tibio.reduce(0, +), 1, 1e-9)
        try esperar(frio[0] > 0.99)
        try esperar(tibio[0] > tibio[1] && tibio[1] > tibio[2])
        try esperar(tibio[1] > 0.3, "con temperatura alta la segunda sale seguido")
        // 100 puntos de desventaja a temperatura 100 dividen el peso por e.
        let dos = Sorteo.probabilidades([c[0], c[1]], temperatura: 100)
        try cerca(dos[0] / dos[1], M_E, 1e-9)
    }

    prueba("con el mismo dado sale la misma jugada") {
        let c = [Candidata(jugada: "a", puntaje: 0), Candidata(jugada: "b", puntaje: 0), Candidata(jugada: "c", puntaje: 0)]
        try igual(Sorteo.elegir(c, temperatura: 100, dado: 0)?.jugada, "a")
        try igual(Sorteo.elegir(c, temperatura: 100, dado: 0.34)?.jugada, "b")
        try igual(Sorteo.elegir(c, temperatura: 100, dado: 0.99)?.jugada, "c")
        try esperar(Sorteo.elegir([], temperatura: 100, dado: 0.5) == nil)
    }

    prueba("para el sorteo, un mate y ganar la dama pesan lo mismo") {
        let c = [Candidata(jugada: "mate", puntaje: 99_999), Candidata(jugada: "dama", puntaje: 1600)]
        let p = Sorteo.probabilidades(c, temperatura: 50)
        try cerca(p[0], 0.5, 1e-9)
    }

    prueba("se leen las candidatas de la salida del motor") {
        let salida = [
            "info string NNUE evaluation using nn-1a298aa575a0.nnue",
            "info depth 1 seldepth 2 multipv 1 score cp -12 nodes 61 nps 61000 hashfull 0 tbhits 0 time 1 pv e7e5",
            "info depth 1 seldepth 2 multipv 2 score cp -15 nodes 61 nps 61000 hashfull 0 tbhits 0 time 1 pv c7c5",
            "info depth 2 seldepth 3 multipv 1 score cp -2 nodes 564 nps 564000 hashfull 0 tbhits 0 time 1 pv e7e5",
            "info depth 2 seldepth 3 multipv 2 score cp -12 upperbound nodes 564 nps 564000 time 1 pv c7c5 c2c3",
            "info depth 2 seldepth 4 multipv 3 score mate -3 nodes 564 nps 564000 time 1 pv c7c6",
            "bestmove e7e5 ponder g1f3",
        ]
        try igual(Motor.candidatas(en: salida), [
            Candidata(jugada: "e7e5", puntaje: -2),
            Candidata(jugada: "c7c5", puntaje: -12),
            Candidata(jugada: "c7c6", puntaje: -99_997),
        ])
        try igual(Motor.candidatas(en: ["info depth 5 score mate 2 pv a1a8 g8h7"]), [Candidata(jugada: "a1a8", puntaje: 99_998)])
        try igual(Motor.candidatas(en: ["bestmove e2e4"]), [])
    }

    prueba("la pérdida de una elección se mide contra la mejor candidata") {
        let c = [Candidata(jugada: "a", puntaje: 40), Candidata(jugada: "b", puntaje: -260)]
        try igual(Motor.Eleccion(jugada: "b", candidatas: c).perdida, 300)
        try igual(Motor.Eleccion(jugada: "a", candidatas: c).perdida, 0)
        try igual(Motor.Eleccion(jugada: "z", candidatas: []).perdida, 0)
    }
}

func pruebasMotor() {
    print("\nMotor (Stockfish)")
    guard let ruta = rutaDelMotor() else {
        print("  (no encontré Stockfish: estas pruebas se saltan; ver herramientas/motor.sh)")
        return
    }
    var arrancado: Motor?
    prueba("el motor arranca y contesta") { arrancado = try Motor(ruta: ruta) }
    guard let motor = arrancado else { return }
    defer { motor.cerrar() }

    prueba("las jugadas legales y la posición coinciden con las de Stockfish en partidas al azar") {
        var azar = Azar(semilla: 2026)
        var revisadas = 0, enroques = 0, coronaciones = 0, alPaso = 0
        let salidas = [
            Posicion.fenInicial, Posicion.fenInicial, Posicion.fenInicial, Posicion.fenInicial,
            "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
            "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1",
            "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1",
            "4k3/pppppppp/8/8/8/8/PPPPPPPP/4K3 w - - 0 1",
        ]
        for fen in salidas {
            var partida = Partida(desde: try posicion(fen))
            while partida.enCurso, partida.jugadas.count < 140 {
                let hechas = partida.jugadas.map(\.uci)
                let mias = Set(partida.jugables.map(\.uci))
                let suyas = try legalesSegunStockfish(motor, jugadas: hechas, desde: fen)
                if mias != suyas {
                    let sobran = mias.subtracting(suyas).sorted(), faltan = suyas.subtracting(mias).sorted()
                    throw Falla(description: "en \(partida.actual.fen) sobran \(sobran) y faltan \(faltan)")
                }
                try igual(partida.actual.fen, try fenSegunStockfish(motor, jugadas: hechas, desde: fen))
                revisadas += 1
                // Al azar, pero si hay un enroque, una captura al paso o una coronación a mano, la mitad de las veces
                // se juega: son las jugadas donde más fácil se esconde un error.
                let antes = partida.actual
                func esEnroque(_ j: Jugada) -> Bool { antes[j.desde]?.tipo == .rey && abs(j.hasta.columna - j.desde.columna) == 2 }
                func esAlPaso(_ j: Jugada) -> Bool {
                    antes[j.desde]?.tipo == .peon && j.desde.columna != j.hasta.columna && antes[j.hasta] == nil
                }
                let especiales = partida.jugables.filter { esEnroque($0) || esAlPaso($0) || $0.corona != nil }
                let elegir = !especiales.isEmpty && Bool.random(using: &azar) ? especiales : partida.jugables
                guard let j = elegir.randomElement(using: &azar) else { break }
                if esEnroque(j) { enroques += 1 }
                if esAlPaso(j) { alPaso += 1 }
                if j.corona != nil { coronaciones += 1 }
                partida.jugar(j)
            }
        }
        print("        \(revisadas) posiciones, con \(enroques) enroques, \(coronaciones) coronaciones y \(alPaso) capturas al paso")
        try esperar(revisadas > 400)
        try esperar(enroques > 0 && coronaciones > 0 && alPaso > 0, "las partidas al azar tienen que pasar por las jugadas especiales")
    }

    prueba("todos los niveles contestan con una jugada legal") {
        let legales = Set(Posicion.inicial.legales().map(\.uci))
        for nivel in Nivel.todos {
            let e = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: nivel)
            try esperar(legales.contains(e.jugada), "nivel \(nivel.numero): \(e.jugada)")
        }
        // A mitad de una partida, con las jugadas anteriores.
        let previas = ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5"]
        var p = Partida()
        for t in previas { p.jugar(try jugada(t)) }
        for nivel in Nivel.todos {
            let e = try motor.pensar(fen: Posicion.fenInicial, jugadas: previas, nivel: nivel)
            try esperar(p.jugables.contains { $0.uci == e.jugada }, "nivel \(nivel.numero): \(e.jugada)")
        }
    }

    prueba("los niveles de sorteo comparan varias candidatas y el dado decide") {
        let nivel = Nivel.numero(1)
        let mejor = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: nivel, dado: { 0 })
        try esperar(mejor.candidatas.count >= 8, "candidatas: \(mejor.candidatas.count)")
        try igual(mejor.jugada, mejor.candidatas[0].jugada)
        try igual(mejor.perdida, 0)
        let peor = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: nivel, dado: { 0.999999 })
        try igual(peor.jugada, peor.candidatas[peor.candidatas.count - 1].jugada)
        try esperar(peor.perdida >= 0)
    }

    prueba("a toda su fuerza encuentra el mate en una") {
        let e = try motor.pensar(fen: "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1", jugadas: [], nivel: Nivel.numero(8))
        try igual(e.jugada, "a1a8")
    }

    prueba("sin jugadas legales, el motor lo dice") {
        do {
            _ = try motor.pensar(fen: "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1", jugadas: [], nivel: Nivel.numero(8))
            throw Falla(description: "contestó una jugada en una posición ahogada")
        } catch Motor.Falla.sinJugada {
        }
    }

    prueba("detener corta una búsqueda larga") {
        let largo = Nivel(numero: 8, nombre: "prueba", modo: .pleno(ms: 8000))
        let inicio = Date()
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.15) { motor.detener() }
        let e = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: largo)
        try esperar(Date().timeIntervalSince(inicio) < 2, "tardó \(Date().timeIntervalSince(inicio)) s")
        try esperar(Jugada(uci: e.jugada) != nil)
    }

    prueba("una partida nueva deja el motor listo") {
        try motor.nuevaPartida()
        let e = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: Nivel.numero(4))
        try esperar(Jugada(uci: e.jugada) != nil)
    }

    // El mate del pastor: 1. e4 e5 2. Ac4 Cc6 3. Dh5 Cf6 4. Dxf7#.
    var pastor = Partida()
    for texto in ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7"] {
        if let j = Jugada(uci: texto) { pastor.jugar(j) }
    }

    prueba("el motor repasa una partida: un vistazo por posición, con el mate al final") {
        try igual(pastor.final, .mate(ganador: .blancas))
        guard let v = try motor.repasar(pastor) else { throw Falla(description: "el repaso se cortó solo") }
        try igual(v.count, 8)
        try esperar(v[0].mateEn == nil && abs(v[0].puntaje) < 150 && v[0].segunda != nil, "\(v[0])")
        // Antes de la última jugada ve el mate en una; después, ya no hay nada que mirar.
        try igual(v[6].mejor, "h5f7")
        try igual(v[6].mateEn, 1)
        try igual(v[7], Vistazo(mejor: nil, puntaje: -100_000, segunda: nil))
        guard let r = Repaso.armar(partida: pastor, vistazos: v, humano: .blancas, rival: "Pipo") else {
            throw Falla(description: "el repaso no se armó")
        }
        try igual(r.jugadas[6].frase, "¡Jaque mate!")
        try igual(r.jugadas[5].calidad, .grave)
        try esperar(r.jugadas[5].frase.hasPrefix("Con esto puedes dar jaque mate."), r.jugadas[5].frase)
        try igual(r.ventaja[7], 1)
        // Los globos de un repaso de verdad: pocos, uno por casilla, y toda jugada floja con su idea y su flecha.
        try igual(r.jugadas[6].notas.map(\.texto), ["Ataca al rey", "Jaque mate: sin salida"])
        try igual(r.jugadas[6].jaque, Casilla("e8"))
        try igual(r.jugadas[5].notas.first?.texto, "Das mate con esta")
        try igual(r.jugadas[5].notas.first?.flecha, Jugada(uci: "h5f7"))
        for jugada in r.jugadas {
            try esperar(jugada.notas.count <= Frases.maximoDeNotas)
            try igual(Set(jugada.notas.map(\.casilla)).count, jugada.notas.count)
            if jugada.calidad.floja, let mejor = jugada.mejor {
                try igual(jugada.notas.filter { $0.tono == .idea }.map(\.flecha), [mejor])
            }
        }
        try igual(r.fichas.count, 8)
    }

    prueba("el repaso se deja cuando se le dice, sin mirar el resto") {
        var preguntas = 0
        let v = try motor.repasar(pastor) { hechas in
            preguntas += 1
            return hechas < 3
        }
        try esperar(v == nil)
        try igual(preguntas, 4)
    }

    prueba("después de repasar, el motor vuelve a jugar a su nivel") {
        // El repaso pide dos candidatas a toda fuerza; el nivel 1 vuelve a pedir las suyas y el 6, su límite.
        let suelto = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: Nivel.numero(1), dado: { 0 })
        try esperar(suelto.candidatas.count >= 8, "candidatas: \(suelto.candidatas.count)")
        _ = try motor.mirar(fen: Posicion.fenInicial, jugadas: [])
        let limitado = try motor.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: Nivel.numero(6))
        try esperar(limitado.candidatas.count <= 1 && Jugada(uci: limitado.jugada) != nil)
    }

    prueba("un motor cerrado falla sin quedarse esperando") {
        let otro = try Motor(ruta: ruta)
        try esperar(otro.vivo)
        otro.cerrar()
        let inicio = Date()
        do {
            _ = try otro.pensar(fen: Posicion.fenInicial, jugadas: [], nivel: Nivel.numero(1))
            throw Falla(description: "contestó estando cerrado")
        } catch is Motor.Falla {
        }
        try esperar(Date().timeIntervalSince(inicio) < 2)
        try esperar(!otro.vivo)
    }

    prueba("una ruta que no es un motor da un error claro") {
        do {
            _ = try Motor(ruta: URL(fileURLWithPath: "/no/existe/stockfish"))
            throw Falla(description: "arrancó")
        } catch is Motor.Falla {
        }
    }
}
