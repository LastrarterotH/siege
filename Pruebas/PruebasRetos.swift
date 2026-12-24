import Foundation

/// Los retos de cada rival, las estrellas que dejan y el rango de quien juega.
func pruebasRetos() {
    print("\nRetos, estrellas y rango")

    /// Una partida desde un FEN (o desde el inicio), con las jugadas dadas ya hechas.
    func partida(_ fen: String? = nil, _ jugadas: String = "", linea: Int = #line) throws -> Partida {
        var p = try fen.map { Partida(desde: try posicion($0, linea: linea)) } ?? Partida()
        for texto in jugadas.split(separator: " ") {
            guard p.jugar(try jugada(String(texto), linea: linea)) else { throw Falla(description: "línea \(linea): \(texto) no es legal") }
        }
        return p
    }
    func reto(_ id: String, linea: Int = #line) throws -> Reto {
        guard let r = Retos.reto(id) else { throw Falla(description: "línea \(linea): no existe el reto \(id)") }
        return r
    }
    /// Cómo queda un reto tras esas jugadas, jugando la persona con `humano`.
    func estado(_ id: String, _ jugadas: String, fen: String? = nil, humano: Bando = .blancas, deshizo: Bool = false,
                linea: Int = #line) throws -> EstadoReto {
        try reto(id, linea: linea).estado(en: try partida(fen, jugadas, linea: linea), humano: humano, deshizo: deshizo)
    }

    // El rey negro encerrado tras sus peones: Ta8 es mate.
    let mateEnUna = "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"
    // El mate del loco: ganan las negras en dos jugadas.
    let mateDelLoco = "f2f3 e7e5 g2g4 d8h4"
    // Una partida que las blancas pierden en su décima jugada, sin perder la dama ni regalar nada: la torre da mate en b1.
    let pasillo = "1r4k1/5ppp/8/8/8/8/Q4PPP/6K1 w - - 0 1"
    let derrotaLarga = "a2a6 h7h6 a6a7 g8h7 a7a6 h7g8 a6a7 h6h5 a7a6 g8h7 a6a7 h7g8 a7a6 h5h4 a6a7 g8h7 a7a6 h7g8 a6a7 b8b1"

    // MARK: La lista

    prueba("cada rival tiene tres retos, con texto corto, pista y un identificador que no se repite") {
        try igual(Retos.todos.count, 24)
        try igual(Set(Retos.todos.map(\.id)).count, 24)
        for rival in Elenco.todos {
            let suyos = Retos.de(nivel: rival.nivel)
            try igual(suyos.count, 3)
            for r in suyos {
                try esperar(r.id.hasPrefix("\(rival.nivel)-"), r.id)
                // Tienen que caber en una línea del panel y en el globo de quien juega.
                try esperar((8...38).contains(r.texto.count), "\(r.texto): \(r.texto.count) letras")
                try esperar((12...52).contains(r.pista.count), "\(r.pista): \(r.pista.count) letras")
                for texto in [r.texto, r.pista] {
                    try esperar(!texto.contains("—") && !texto.contains("–") && !texto.contains("“") && !texto.contains("”"), texto)
                    try esperar(!texto.lowercased().contains("criterio") && !texto.lowercased().contains("sentido"), texto)
                }
            }
        }
        try esperar(Retos.de(nivel: 9).isEmpty)
    }

    // MARK: Cada regla

    prueba("abrir con un peón del centro se decide en la primera jugada, con blancas y con negras") {
        try igual(try estado("1-centro", ""), .pendiente)
        try igual(try estado("1-centro", "e2e4"), .logrado)
        try igual(try estado("1-centro", "d2d4 d7d5 c2c4"), .logrado)
        try igual(try estado("1-centro", "e2e3"), .fallado)
        try igual(try estado("1-centro", "g1f3 d7d5 e2e4"), .fallado)
        // Con negras cuenta la primera jugada propia, no la del rival.
        try igual(try estado("1-centro", "e2e4", humano: .negras), .pendiente)
        try igual(try estado("1-centro", "e2e4 e7e5", humano: .negras), .logrado)
        try igual(try estado("1-centro", "e2e4 g8f6", humano: .negras), .fallado)
    }

    prueba("sacar un caballo y un alfil no tiene plazo; sacar los dos caballos en 8 jugadas, sí") {
        try igual(try estado("1-sacar", "g1f3 d7d5"), .pendiente)
        try igual(try estado("1-sacar", "g1f3 d7d5 e2e4 d5e4 f1c4"), .logrado)
        // El caballo que va y vuelve cuenta una vez; el del rival no cuenta.
        try igual(try estado("3-caballos", "g1f3 g8f6 f3g1 f6g8 g1f3 b8c6"), .pendiente)
        try igual(try estado("3-caballos", "g1f3 g8f6 b1c3"), .logrado)
        // Ocho jugadas propias sin sacar el segundo: ya no se puede.
        let lento = "g1f3 g8f6 a2a3 a7a6 b2b3 b7b6 c2c3 c7c6 d2d3 d7d6 e2e3 e7e6 g2g3 g7g6 h2h3 h7h6"
        try igual(try estado("3-caballos", lento), .fallado)
        try igual(try estado("3-caballos", lento + " b1d2"), .fallado)
        // Con negras, las casillas de partida son las de la fila 8.
        try igual(try estado("3-caballos", "e2e4 g8f6 d2d4 b8c6", humano: .negras), .logrado)
    }

    prueba("enrocar a tiempo y la apertura completa de Paltosky") {
        let enroque = "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1"
        try igual(try estado("5-enroque", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5"), .pendiente)
        try igual(try estado("5-enroque", enroque), .logrado)
        // Falta sacar el otro caballo y el otro alfil.
        try igual(try estado("8-apertura", enroque), .pendiente)
        try igual(try estado("8-apertura", enroque + " g8f6 b1c3 d7d6 d2d3 c8g4 c1g5"), .logrado)
        // Con el rey movido sin enrocar ya no se puede ganar enrocado.
        try igual(try estado("7-enrocado", "e2e4 e7e5 e1e2"), .fallado)
        try igual(try estado("7-enrocado", enroque), .pendiente)
    }

    prueba("capturar con una pieza, capturar una pieza y capturar una sin defensa") {
        // El peón de e4 captura en d5, defendido por la dama; después el caballo captura un peón sin defensa.
        try igual(try estado("3-captura", "e2e4 d7d5 e4d5"), .pendiente)
        try igual(try estado("2-sola", "e2e4 d7d5 e4d5"), .pendiente)
        try igual(try estado("3-captura", "g1f3 e7e5 f3e5"), .logrado)
        try igual(try estado("2-sola", "g1f3 e7e5 f3e5"), .logrado)
        try igual(try estado("4-captura", "e2e4 a7a6 f1a6"), .logrado)
        try igual(try estado("4-captura", "e2e4 a7a6 f1a6 b7a6", humano: .negras), .pendiente)
        // Capturar la dama: el peón de e4 se la lleva en d5.
        try igual(try estado("6-captura", "e2e4 d7d5 e4d5 d8d5 b1c3 a7a6 c3d5"), .logrado)
        try igual(try estado("5-captura", "a2a4 b7b5 a4b5 a7a6 a1a6"), .logrado)
        // La captura al paso es de un peón: no cuenta como pieza sin defensa ni como captura de caballo.
        try igual(try estado("2-sola", "e2e4 a7a6 e4e5 d7d5 e5d6"), .pendiente)
    }

    prueba("dar jaque, y dar jaque con una pieza en particular") {
        try igual(try estado("1-jaque", "e2e4 f7f6"), .pendiente)
        try igual(try estado("1-jaque", "e2e4 f7f6 d1h5"), .logrado)
        // El jaque de la dama no es de caballo ni de peón.
        try igual(try estado("3-jaque", "e2e4 f7f6 d1h5"), .pendiente)
        try igual(try estado("2-peon", "e2e4 f7f6 d1h5"), .pendiente)
        try igual(try estado("3-jaque", "g1f3 a7a6 f3e5 a6a5 e5d7 a5a4 d7f6"), .logrado)
        try igual(try estado("2-peon", "", fen: "4k3/8/3P4/8/8/8/8/4K3 w - - 0 1"), .pendiente)
        try igual(try estado("2-peon", "d6d7", fen: "4k3/8/3P4/8/8/8/8/4K3 w - - 0 1"), .logrado)
        // Jaque a la descubierta: mueve el alfil y la que ataca al rey es la torre. No es jaque de alfil.
        let descubierta = "4k3/8/8/8/8/8/4B3/4RK2 w - - 0 1"
        try igual(try estado("1-jaque", "e2d3", fen: descubierta), .logrado)
        try igual(Reto(id: "x", nivel: 0, texto: "", pista: "", regla: .jaqueCon(.alfil))
            .estado(en: try partida(descubierta, "e2d3"), humano: .blancas), .pendiente)
        // Un peón que corona dama y da jaque no es jaque de peón.
        try igual(try estado("2-peon", "a7a8q", fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1"), .pendiente)
        try igual(try estado("7-coronar", "a7a8q", fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1"), .logrado)
    }

    prueba("cuidar la dama: perderla falla al tiro; no perderla se premia al terminar") {
        try igual(try estado("2-dama", "e2e4 e7e5"), .pendiente)
        // La dama blanca sale a h5 y el caballo se la lleva.
        try igual(try estado("2-dama", "e2e4 g8f6 d1h5 f6h5"), .fallado)
        try igual(try estado("6-ganar", "e2e4 g8f6 d1h5 f6h5"), .fallado)
        // Al terminar con la dama viva: la estrella de Trasto sale aunque se pierda, si la partida duró diez jugadas.
        // Perder enseguida no es haberla cuidado. La de Dama Brava pide ganar.
        try igual(try estado("2-dama", mateDelLoco), .fallado)
        try igual(try partida(pasillo, derrotaLarga).final, .mate(ganador: .negras))
        try igual(try estado("2-dama", derrotaLarga, fen: pasillo), .logrado)
        try igual(try estado("6-ganar", derrotaLarga, fen: pasillo), .fallado)
        try igual(try estado("6-ganar", mateDelLoco), .fallado)
        try igual(try estado("6-ganar", mateDelLoco, humano: .negras), .logrado)
        try igual(try estado("2-dama", "a1a8", fen: mateEnUna), .logrado)
    }

    prueba("regalar una pieza es que capturen una sin defensa; los peones y los cambios no cuentan") {
        // El alfil va a a6, donde lo defiende... nadie: el peón de b7 lo captura.
        try igual(try estado("4-regalar", "e2e4 e7e5 f1a6 b7a6"), .fallado)
        // Un peón perdido no es regalar una pieza.
        try igual(try estado("4-regalar", "e2e4 d7d5 a2a3 d5e4"), .pendiente)
        // El caballo de f3 está defendido por la dama y el peón: si lo capturan, no fue un regalo.
        try igual(try estado("4-regalar", "g1f3 d7d6 e2e4 c8g4 a2a3 g4f3"), .pendiente)
        try igual(try estado("4-regalar", "a1a8", fen: mateEnUna), .logrado)
        // Un cambio que empezó la persona no es un regalo: el alfil captura un caballo y lo recapturan.
        try igual(try estado("4-regalar", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6 d7c6"), .pendiente)
        // Pero dar el alfil por un peón, sí.
        try igual(try estado("4-regalar", "e2e4 d7d5 f1b5 c7c6 b5c6 b7c6"), .fallado)
        // Perdiendo, cuenta solo si la partida duró diez jugadas.
        try igual(try estado("4-regalar", mateDelLoco), .fallado)
        try igual(try estado("4-regalar", derrotaLarga, fen: pasillo), .logrado)
    }

    prueba("la torre en columna abierta, la dama en casa y los jaques recibidos") {
        try igual(try estado("5-columna", "a2a4 b7b5 a4b5 a7a6 b5a6"), .pendiente)
        // Sin peones en la columna a, la torre de a1 ya está en una columna abierta.
        try igual(try estado("5-columna", "a2a4 b7b5 a4b5 a7a6 b5a6 c8a6 h2h3 a6c8 h3h4"), .logrado)

        try igual(try estado("6-paciencia", "e2e4 e7e5 d1h5"), .fallado)
        let seis = "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 d2d3 d7d6 b1c3 g8f6 c1g5"
        try igual(try estado("6-paciencia", seis), .logrado)
        try igual(try estado("6-paciencia", "e2e4 e7e5 g1f3 b8c6"), .pendiente)
        // Después de las seis, mover la dama ya no importa.
        try igual(try estado("6-paciencia", seis + " h7h6 d1d2"), .logrado)
        // Perder antes de las seis no es haber tenido paciencia; ganar antes, sí.
        try igual(try estado("6-paciencia", mateDelLoco), .fallado)
        try igual(try estado("6-paciencia", "a1a8", fen: mateEnUna), .logrado)

        try igual(try estado("7-jaques", "e2e4 e7e5"), .pendiente)
        // La dama negra persigue al rey blanco: al tercer jaque, el reto se pierde.
        let persecucion = "7k/8/8/8/3K4/8/q7/8 b - - 0 1"
        try igual(try estado("7-jaques", "a2a1 d4d5 a1a5 d5d6", fen: persecucion), .pendiente)
        try igual(try estado("7-jaques", "a2a1 d4d5 a1a5 d5d6 a5a6", fen: persecucion), .fallado)
        try igual(try estado("7-jaques", "a1a8", fen: mateEnUna), .logrado)
        try igual(try estado("7-jaques", mateDelLoco), .fallado)
        try igual(try estado("7-jaques", derrotaLarga, fen: pasillo), .logrado)
    }

    prueba("los retos de ganar se deciden al final, y deshacer bota el de no deshacer") {
        try igual(try estado("8-jefe", "e2e4"), .pendiente)
        try igual(try estado("8-jefe", "a1a8", fen: mateEnUna), .logrado)
        try igual(try estado("8-jefe", mateDelLoco), .fallado)
        try igual(try estado("8-firme", "e2e4"), .pendiente)
        try igual(try estado("8-firme", "e2e4", deshizo: true), .fallado)
        try igual(try estado("8-firme", "a1a8", fen: mateEnUna), .logrado)
        try igual(try estado("8-firme", "a1a8", fen: mateEnUna, deshizo: true), .fallado)
        // Rey ahogado: nadie ganó.
        try igual(try estado("8-jefe", "", fen: "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"), .fallado)
        // Lo que se logra en cualquier momento, si la partida terminó sin lograrlo, queda fallado.
        try igual(try estado("3-captura", mateDelLoco), .fallado)
    }

    prueba("ganar enrocado: hay que enrocar y dar mate") {
        // Las blancas enrocan y después dan mate con la torre.
        let fen = "6k1/5ppp/8/8/8/8/5PPP/R3K2R w KQ - 0 1"
        try igual(try estado("7-enrocado", "e1g1 g8h8", fen: fen), .pendiente)
        try igual(try estado("7-enrocado", "e1g1 g8h8 a1a8", fen: fen), .logrado)
        // Sin enrocar, el mismo mate no da la estrella.
        try igual(try estado("7-enrocado", "a1a8", fen: fen), .fallado)
    }

    // MARK: Estrellas

    prueba("cobrar una partida deja las estrellas nuevas con sus puntos, y la segunda vez no las repite") {
        var perfil = Perfil(nombre: "")
        // Contra Pipo: la torre da mate. Es jaque (una estrella); no abrió al centro ni sacó piezas.
        let p = try partida(mateEnUna, "a1a8")
        guard let cierre = perfil.cobrar(p, humano: .blancas, nivel: 1, deshizo: false) else { throw Falla(description: "no cobró") }
        try igual(cierre.retos.map(\.reto.id), ["1-centro", "1-sacar", "1-jaque"])
        try igual(cierre.retos.map(\.logrado), [false, false, true])
        try igual(cierre.retos.map(\.nueva), [false, false, true])
        try igual(cierre.estrellasNuevas, 1)
        try igual(perfil.estrellas(deNivel: 1), 1)
        try igual(perfil.totalDeEstrellas, 1)
        try esperar(cierre.marcador.logros.contains(.estrella))

        guard let otra = perfil.cobrar(p, humano: .blancas, nivel: 1, deshizo: false) else { throw Falla(description: "no cobró") }
        try igual(otra.retos.map(\.logrado), [false, false, true])
        try igual(otra.retos.map(\.nueva), [false, false, false])
        try igual(otra.retos.map(\.teniaEstrella), [false, false, true])
        try igual(otra.retos.map(\.encendida), [false, false, true])
        try igual(otra.estrellasNuevas, 0)
        try esperar(!otra.marcador.logros.contains(.estrella))
        try igual(perfil.totalDeEstrellas, 1)
    }

    prueba("una estrella lograda en una partida perdida se guarda igual") {
        var perfil = Perfil(nombre: "")
        // Con negras contra Pipo: se abre con el peón de rey y después cae el mate del pastor.
        let mateDelPastor = "e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7"
        guard let cierre = perfil.cobrar(try partida(nil, mateDelPastor), humano: .negras, nivel: 1, deshizo: false) else {
            throw Falla(description: "no cobró")
        }
        try igual(cierre.resultado, .derrota)
        try igual(cierre.retos.map(\.nueva), [true, false, false])
        try igual(perfil.estrellas(deNivel: 1), 1)
        // Derrota 10 y una estrella 40.
        try igual(cierre.total, 10 + Retos.puntosPorEstrella)
        try esperar(perfil.vencidos.isEmpty)
    }

    prueba("las estrellas se guardan con el perfil, y un perfil de antes abre sin ellas") {
        var perfil = Perfil(nombre: "Alex")
        perfil.ganarEstrella(try reto("3-captura"))
        perfil.ganarEstrella(try reto("1-jaque"))
        try esperar(!perfil.ganarEstrella(try reto("1-jaque")))
        guard let datos = perfil.datos, let leido = Perfil(datos: datos) else { throw Falla(description: "no se pudo guardar") }
        try igual(leido, perfil)
        try igual(leido.totalDeEstrellas, 2)
        let viejo = Data(#"{"nombre":"Alex","puntos":945,"vencidos":[1,2],"comprados":["palta"],"puestos":{"sombrero":"palta"}}"#.utf8)
        guard let deAntes = Perfil(datos: viejo) else { throw Falla(description: "no leyó el perfil de antes") }
        try igual(deAntes.totalDeEstrellas, 0)
        try igual(deAntes.puntos, 945)
        try igual(deAntes.rango, .aprendiz)
    }

    // MARK: Rango

    prueba("el rango sube con las estrellas y termina en Leyenda con las 24") {
        try igual(Rango.con(estrellas: 0), .aprendiz)
        try igual(Rango.con(estrellas: 2), .aprendiz)
        try igual(Rango.con(estrellas: 3), .centinela)
        try igual(Rango.con(estrellas: 11), .estratega)
        try igual(Rango.con(estrellas: 23), .prodigio)
        try igual(Rango.con(estrellas: 24), .leyenda)
        try igual(Rango.con(estrellas: 99), .leyenda)
        try igual(Rango.leyenda.desde, Retos.todos.count)
        try igual(Rango.aprendiz.siguiente, .centinela)
        try igual(Rango.leyenda.siguiente, nil)
        var antes = -1
        for r in Rango.allCases {
            try esperar(r.desde > antes && !r.nombre.isEmpty)
            antes = r.desde
        }
    }

    prueba("subir de rango queda anotado en el cierre de esa partida") {
        var perfil = Perfil(nombre: "")
        perfil.ganarEstrella(try reto("3-captura"))
        perfil.ganarEstrella(try reto("3-jaque"))
        // La tercera estrella llega con el jaque a Pipo: de Aprendiz a Centinela.
        let cierre = perfil.cobrar(try partida(mateEnUna, "a1a8"), humano: .blancas, nivel: 1, deshizo: false)
        try igual(cierre?.rangoNuevo, .centinela)
        let otra = perfil.cobrar(try partida(mateEnUna, "a1a8"), humano: .blancas, nivel: 1, deshizo: false)
        try igual(otra?.rangoNuevo, nil)
    }

    prueba("el resumen corto junta lo del tablero en una línea y deja lo del final") {
        var m = Marcador()
        m.anotar([.captura(.peon), .jaque, .captura(.torre), .enroque, .mate, .victoria(nivel: 2), .sinDeshacer, .estrella, .estrella])
        let r = m.resumenCorto
        try igual(r.map(\.texto), ["Tus jugadas en el tablero", "Ganaste la partida", "Sin deshacer ninguna jugada", "Estrella nueva"])
        try igual(r.map(\.veces), [1, 1, 1, 2])
        try igual(r.reduce(0) { $0 + $1.puntos }, m.total)
        var solo = Marcador()
        solo.anotar([.derrota])
        try igual(solo.resumenCorto.map(\.texto), ["Jugaste hasta el final"])
    }
}
