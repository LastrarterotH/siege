import Foundation

/// Los rivales y sus frases, la tienda, lo que dicen los personajes y el cobro de una partida terminada.
func pruebasElenco() {
    print("\nElenco, tienda, diálogo y cierre")

    /// Una mesa desde un FEN (o desde el inicio), con las jugadas dadas ya hechas.
    func mesa(_ fen: String? = nil, _ humano: Bando = .blancas, _ jugadas: String = "", linea: Int = #line) throws -> Mesa {
        var partida = try fen.map { Partida(desde: try posicion($0, linea: linea)) } ?? Partida()
        for texto in jugadas.split(separator: " ") {
            guard partida.jugar(try jugada(String(texto), linea: linea)) else { throw Falla(description: "línea \(linea): \(texto) no es legal") }
        }
        return Mesa(partida: partida, humano: humano)
    }
    func articulo(_ id: String, linea: Int = #line) throws -> Articulo {
        guard let a = Tienda.articulo(id) else { throw Falla(description: "línea \(linea): no existe el artículo \(id)") }
        return a
    }

    // El rey negro encerrado tras sus peones: Ta8 es mate.
    let mateEnUna = "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"

    // MARK: Elenco

    prueba("hay un rival por nivel, en orden, y cada uno tiene frases para todo momento") {
        try igual(Elenco.todos.map(\.nivel), Nivel.todos.map(\.numero))
        try igual(Set(Elenco.todos.map(\.nombre)).count, Elenco.todos.count)
        for r in Elenco.todos {
            for m in Momento.allCases {
                try esperar(!(r.frases[m] ?? []).isEmpty, "\(r.nombre) no tiene frase para \(m)")
                try esperar(!r.frase(m).isEmpty)
            }
            try esperar(!r.comoJuega.isEmpty && !r.quien.isEmpty)
        }
        try igual(Elenco.nivel(0).nombre, "Pipo")
        try igual(Elenco.nivel(99).nombre, "Maestro Paltosky")
    }

    prueba("las frases caben en el globo y siguen las reglas de escritura") {
        var textos: [String] = Tienda.articulos.map(\.nombre) + Elenco.todos.map(\.comoJuega)
        for r in Elenco.todos { for lista in r.frases.values { textos += lista } }
        for t in textos {
            try esperar(!t.contains("—") && !t.contains("–"), "con raya: \(t)")
            try esperar(!t.contains("“") && !t.contains("”") && !t.contains("«"), "con comillas curvas: \(t)")
            let bajo = t.lowercased()
            try esperar(!bajo.contains("criterio") && !bajo.contains("sentido"), "palabra vetada: \(t)")
        }
        for r in Elenco.todos {
            for lista in r.frases.values {
                for f in lista { try esperar(f.count <= 52, "\(r.nombre), muy larga (\(f.count)): \(f)") }
            }
        }
    }

    prueba("la variante elige entre las frases y da la vuelta") {
        let pipo = Elenco.nivel(1)
        let saludos = pipo.frases[.saludo] ?? []
        try esperar(saludos.count >= 2)
        try igual(pipo.frase(.saludo, variante: 0), saludos[0])
        try igual(pipo.frase(.saludo, variante: 1), saludos[1])
        try igual(pipo.frase(.saludo, variante: saludos.count), saludos[0])
    }

    // MARK: Tienda

    prueba("la tienda: ids únicos, precio en lo que se compra y todo rival regala algo") {
        try igual(Set(Tienda.articulos.map(\.id)).count, Tienda.articulos.count)
        for a in Tienda.articulos {
            if a.premioDeNivel == nil { try esperar(a.precio > 0, "\(a.id) no tiene precio") }
            if let n = a.premioDeNivel { try esperar((1...8).contains(n), "\(a.id) es premio del nivel \(n)") }
        }
        for n in 1...8 { try esperar(!Tienda.premios(deNivel: n).isEmpty, "el rival \(n) no regala nada") }
        for c in Categoria.allCases {
            let suyos = Tienda.de(c)
            try esperar(!suyos.isEmpty, "\(c) está vacía")
            // La tienda muestra dos filas de cinco: no cabe más por sección.
            try esperar(suyos.count <= 10, "\(c) tiene \(suyos.count)")
            try esperar(suyos.allSatisfy { $0.categoria == c })
        }
        try igual(Tienda.de(.sombrero).map(\.id).prefix(4).map { $0 }, ["gorra", "palta", "mago", "corona"])
        try igual(Tienda.de(.sombrero).last?.id, "corona-real")
    }

    prueba("cada artículo le cambia algo al personaje") {
        let base = DibujoPersonajes.jugador
        for a in Tienda.articulos {
            try esperar(Tienda.vestir(base, con: [a.categoria: a.id]) != base, "\(a.id) no cambia nada")
        }
    }

    prueba("vestir aplica lo puesto, uno por categoría, e ignora lo que no reconoce") {
        let base = DibujoPersonajes.jugador
        let vestido = Tienda.vestir(base, con: [.sombrero: "mago", .lentes: "lentes-de-sol", .capa: "capa-villano", .tinte: "pelo-azul"])
        try igual(vestido.sombrero, .mago)
        try igual(vestido.lentes, .deSol)
        try igual(vestido.capa, 0xE5281F)
        try esperar(vestido.cuelloAlto)
        try igual(vestido.pelo, 0x3F7BF6)
        try igual(vestido.piel, base.piel)
        try igual(Tienda.vestir(base, con: [.sombrero: "no-existe"]), base)
        // Un artículo guardado en la categoría que no es la suya no se pone.
        try igual(Tienda.vestir(base, con: [.lentes: "gorra"]), base)
    }

    prueba("probarse algo muestra el artículo sobre lo que ya se lleva, sin tocar el perfil") {
        var perfil = Perfil(nombre: "")
        perfil.sumar(500)
        perfil.comprar(try articulo("gorra"))
        perfil.poner(try articulo("gorra"))
        perfil.comprar(try articulo("lentes"))
        perfil.poner(try articulo("lentes"))
        let antes = perfil
        let probado = Tienda.probar(try articulo("mago"), sobre: DibujoPersonajes.jugador, con: perfil)
        try igual(probado.sombrero, .mago)
        try igual(probado.lentes, .redondos)
        try igual(perfil, antes)
        try igual(Tienda.vestir(DibujoPersonajes.jugador, con: perfil).sombrero, .gorra)
    }

    prueba("el fondo del retrato acompaña a la polera") {
        try igual(Vestidor.poleras.count, Vestidor.fondos.count)
        try igual(Vestidor.fondo(de: DibujoPersonajes.jugador), DibujoPersonajes.fondoJugador)
        try esperar(Vestidor.pieles.contains(DibujoPersonajes.jugador.piel))
        try esperar(Vestidor.pelos.contains(DibujoPersonajes.jugador.pelo))
        try esperar(Vestidor.ojos.contains(DibujoPersonajes.jugador.ojos))
        try esperar(Vestidor.poleras.contains(DibujoPersonajes.jugador.colorRopa))
    }

    prueba("el jefe final es un panda, y su cabeza no se ofrece al crear el personaje") {
        let jefe = Elenco.nivel(8)
        try igual(jefe.personaje.rostro, .panda)
        try igual(jefe.personaje.sombrero, .palta)
        try igual(jefe.personaje.ropa, .chaleco)
        try esperar(!Vestidor.rostros.contains(.panda))
        try igual(Vestidor.rostros.count, 4)
        // Sus premios son lo que lleva puesto, y a una persona le cambian eso mismo.
        try igual(Tienda.premios(deNivel: 8).map(\.nombre), ["El monóculo de Paltosky", "El chaleco de Paltosky"])
        let vestido = Tienda.vestir(DibujoPersonajes.jugador, con: [.lentes: "monoculo", .ropa: "chaleco"])
        try igual(vestido.lentes, .monoculo)
        try igual(vestido.ropa, .chaleco)
        try igual(vestido.rostro, DibujoPersonajes.jugador.rostro)
        // La capa de villano, que antes era premio, ahora se compra.
        try igual(Tienda.articulo("capa-villano")?.premioDeNivel, nil)
        try esperar((Tienda.articulo("capa-villano")?.precio ?? 0) > 0)
    }

    prueba("el nombre corto es el de siempre, salvo en quien tiene uno") {
        try igual(Elenco.nivel(8).nombreCorto, "Paltosky")
        for n in 1...7 { try igual(Elenco.nivel(n).nombreCorto, Elenco.nivel(n).nombre) }
    }

    prueba("un personaje guardado antes de esta versión se sigue leyendo") {
        let viejo = #"{"rostro":"nino","piel":15974037,"ojos":5913122,"peinado":"puntas","pelo":2302506,"nariz":"chica","ropa":"polera","colorRopa":3124840,"sombrero":"ninguno","colorSombrero":15018015,"lentes":"ninguno","vello":"ninguno","cuelloAlto":false,"pestanas":false,"aros":false,"cejasBravas":false,"rasgos":[]}"#
        let p = try JSONDecoder().decode(Personaje.self, from: Data(viejo.utf8))
        try igual(p.peinado, .puntas)
        try igual(p.ropa, .polera)
    }

    prueba("el personaje va y vuelve por JSON") {
        let p = Elenco.nivel(8).personaje
        let datos = try JSONEncoder().encode(p)
        try igual(try JSONDecoder().decode(Personaje.self, from: datos), p)
    }

    // MARK: Marcador y cierre

    prueba("el marcador sale de las jugadas de la persona, y deshacer se lleva los puntos") {
        var m = try mesa(nil, .blancas, "e2e4 d7d5 e4d5 d8d5")
        // Las blancas capturaron un peón; la captura de las negras no cuenta para ellas.
        try igual(Puntos.marcador(de: m.partida, humano: .blancas).total, 5)
        try igual(Puntos.marcador(de: m.partida, humano: .negras).total, 5)
        m.deshacer()
        try igual(Puntos.marcador(de: m.partida, humano: .blancas).total, 0)
        try igual(Puntos.marcador(de: Partida(), humano: .blancas).total, 0)
    }

    prueba("cobrar la primera victoria: puntos, premio y rival nuevo; la segunda ya no los trae") {
        var perfil = Perfil(nombre: "")
        let m = try mesa(mateEnUna, .blancas, "a1a8")
        guard let cierre = perfil.cobrar(m.partida, humano: .blancas, nivel: 1, deshizo: false) else { throw Falla(description: "no cobró") }
        try igual(cierre.resultado, .victoria)
        // Mate 50, victoria 40 + 20, primera victoria 50, sin deshacer 30 y la estrella de "Dale jaque a Pipo", 40.
        try igual(cierre.total, 230)
        try igual(perfil.puntos, 230)
        try igual(cierre.premios.map(\.id), ["olla"])
        try esperar(perfil.tiene(try articulo("olla")))
        try igual(cierre.abierto, 2)
        try esperar(perfil.abierto(2) && !perfil.abierto(3))
        try igual(perfil.victorias, 1)

        guard let otra = perfil.cobrar(m.partida, humano: .blancas, nivel: 1, deshizo: true) else { throw Falla(description: "no cobró") }
        try igual(otra.total, 110)
        try esperar(otra.premios.isEmpty)
        try igual(otra.abierto, nil)
        try igual(perfil.puntos, 340)
        try igual(perfil.partidas, 2)
    }

    prueba("cobrar una derrota, unas tablas y una partida sin terminar") {
        var perfil = Perfil(nombre: "")
        let derrota = try mesa(nil, .blancas, "f2f3 e7e5 g2g4 d8h4")
        let d = perfil.cobrar(derrota.partida, humano: .blancas, nivel: 3, deshizo: false)
        try igual(d?.resultado, .derrota)
        try igual(d?.total, 10)
        try esperar(d?.premios.isEmpty == true && d?.abierto == nil)
        try esperar(perfil.vencidos.isEmpty)

        // Rey ahogado: le toca a las negras y no tienen jugada.
        let ahogado = try mesa("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1", .blancas)
        let t = perfil.cobrar(ahogado.partida, humano: .blancas, nivel: 3, deshizo: false)
        try igual(t?.resultado, .tablas)
        try igual(t?.total, 35)
        try igual(perfil.puntos, 45)

        try esperar(perfil.cobrar(Partida(), humano: .blancas, nivel: 1, deshizo: false) == nil)
        try igual(perfil.puntos, 45)
    }

    prueba("vencer a Maestro Paltosky entrega sus dos premios y no abre a nadie más") {
        var perfil = Perfil(nombre: "")
        let m = try mesa(mateEnUna, .blancas, "a1a8")
        let cierre = perfil.cobrar(m.partida, humano: .blancas, nivel: 8, deshizo: false)
        try igual(cierre?.premios.map(\.id), ["monoculo", "chaleco"])
        try igual(cierre?.abierto, nil)
    }

    prueba("el resumen junta las capturas en una línea") {
        var m = Marcador()
        m.anotar([.captura(.peon), .jaque, .captura(.torre), .jaque, .mate])
        let r = m.resumen
        try igual(r.map(\.texto), ["Capturaste piezas", "Diste jaque", "¡Jaque mate!"])
        try igual(r.map(\.veces), [2, 2, 1])
        try igual(r.map(\.puntos), [30, 10, 50])
        try igual(r.reduce(0) { $0 + $1.puntos }, m.total)
        var una = Marcador()
        una.anotar([.captura(.dama)])
        try igual(una.resumen.first?.texto, "Capturaste una pieza")
    }

    // MARK: Diálogo

    prueba("al empezar, la persona pregunta qué mover y el rival saluda") {
        let m = try mesa()
        try igual(m.dichoDelJugador(), "Empiezo yo. ¿Qué muevo?")
        try igual(m.momento(pensando: false), .saludo)
        // Con negras, el rival abre: saluda mientras piensa su primera jugada.
        try igual(try mesa(nil, .negras).momento(pensando: true), .saludo)
        try igual(try mesa(nil, .negras).dichoDelJugador(), "")
    }

    prueba("una pieza en peligro: la persona dice cuál y dónde, y se marca en el tablero") {
        let m = try mesa(nil, .blancas, "e2e4 e7e5 g1f3 b8c6 f3e5 d7d6")
        try igual(m.enPeligro.map(\.nombre), ["e5"])
        try igual(m.dichoDelJugador(), "¡Ojo! Me pueden capturar el caballo de e5.")
        // Mientras juega el rival no se marca nada.
        let espera = try mesa(nil, .blancas, "e2e4 e7e5 g1f3 b8c6 f3e5")
        try esperar(espera.enPeligro.isEmpty)
    }

    prueba("varias piezas en peligro se cuentan") {
        // La dama y la torre blancas, atacadas por dos alfiles y sin defensa.
        let m = try mesa("6k1/8/2b2b2/8/4Q3/8/8/R5K1 w - - 0 1")
        try igual(m.enPeligro.count, 2)
        try igual(m.dichoDelJugador(), "¡Ojo! Tengo 2 piezas en peligro.")
    }

    prueba("jaque, captura y pérdida se dicen con el nombre de la pieza") {
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 d8d5 b1c3 d5e5").dichoDelJugador(), "¡Estoy en jaque! Tengo que salvar a mi rey.")
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 g8f6 f1b5").dichoDelJugador(), "¡Jaque!")
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5").dichoDelJugador(), "¡Capturé un peón!")
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 d8d5 b1c3 d5a5 c3b5 a5b5 f1b5").dichoDelJugador(), "¡Jaque!")
        // Sin jaque de por medio, se nombra la pieza capturada. Los peones están para que quede material con que dar mate.
        try igual(try mesa("7k/7p/8/1q6/8/8/7P/4KB2 w - - 0 1", .blancas, "f1b5").dichoDelJugador(), "¡Capturé la dama!")
        try igual(try mesa("7k/7p/8/1r6/8/8/7P/4KB2 w - - 0 1", .blancas, "f1b5").dichoDelJugador(), "¡Capturé una torre!")
        // El rival captura una torre y no queda nada más en peligro.
        try igual(try mesa("7k/6bp/8/8/8/8/7P/R3K3 b - - 0 1", .blancas, "g7a1").dichoDelJugador(), "Perdí mi torre…")
        // Perder un peón no se lamenta.
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 b1c3 d5e4").dichoDelJugador(), "")
    }

    prueba("elegir una pieza, coronar y terminar la partida") {
        var m = try mesa(nil, .blancas, "e2e4 e7e5")
        m.apretar(try casilla("g1"))
        try igual(m.dichoDelJugador(), "¿A dónde lo llevo?")
        var torre = try mesa("7k/8/8/8/8/8/8/R3K3 w - - 0 1")
        torre.apretar(try casilla("a1"))
        try igual(torre.dichoDelJugador(), "¿A dónde la llevo?")
        var corona = try mesa("1n2k3/P4ppp/8/8/8/8/5PPP/4K3 w - - 0 1")
        corona.apretar(try casilla("a7"))
        corona.apretar(try casilla("a8"))
        try igual(corona.dichoDelJugador(), "¡Mi peón llegó al final! ¿En qué lo convierto?")
        try igual(try mesa(mateEnUna, .blancas, "a1a8").dichoDelJugador(), "¡Jaque mate! ¡Gané!")
        try igual(try mesa(nil, .blancas, "f2f3 e7e5 g2g4 d8h4").dichoDelJugador(), "Me ganó. La próxima va a ser distinta.")
        try igual(try mesa("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").dichoDelJugador(), "Empate. Estuvo reñida.")
    }

    prueba("el momento del rival sigue a la partida") {
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5").momento(pensando: true), .perdioPieza)
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 d8d5").momento(pensando: false), .capturo)
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 d8d5 b1c3 d5e5").momento(pensando: false), .daJaque)
        try igual(try mesa(nil, .blancas, "e2e4 d7d5 e4d5 g8f6 f1b5").momento(pensando: true), .enJaque)
        try igual(try mesa(nil, .blancas, "e2e4 e7e5 g1f3").momento(pensando: true), .piensa)
        try igual(try mesa(nil, .blancas, "e2e4 e7e5 g1f3 b8c6").momento(pensando: false), .espera)
        try igual(try mesa(mateEnUna, .blancas, "a1a8").momento(pensando: false), .perdio)
        try igual(try mesa(nil, .blancas, "f2f3 e7e5 g2g4 d8h4").momento(pensando: false), .gano)
        try igual(try mesa("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").momento(pensando: false), .tablas)
        // Con una torre de más, el rival va ganando; con una dama de menos, perdiendo.
        try igual(try mesa("r3k3/8/8/8/8/8/8/4K3 w - - 0 1", .blancas, "e1e2 e8e7").momento(pensando: false), .vaGanando)
        try igual(try mesa("4k3/8/8/8/8/8/8/3QK3 w - - 0 1", .blancas, "e1e2 e8e7").momento(pensando: false), .vaPerdiendo)
    }

    prueba("la escena junta caras y frases, y cada rival tiene su cara de reposo") {
        let rey = Elenco.nivel(7), brida = Elenco.nivel(3)
        let m = try mesa(nil, .blancas, "e2e4 e7e5 g1f3 b8c6")
        let escena = m.escena(pensando: false, rival: rey)
        try igual(escena.jugador, .tranquilo)
        // Rey Roque está enojado aunque no pase nada.
        try igual(escena.rival, .enojado)
        try igual(m.escena(pensando: false, rival: brida).rival, .tranquilo)
        try esperar((rey.frases[.espera] ?? []).contains(escena.dichoRival))
        try igual(escena.dichoJugador, "")
        try esperar(escena.peligro.isEmpty)
        // Cuando sí pasa algo, manda la cara del momento.
        try igual(try mesa(mateEnUna, .blancas, "a1a8").escena(pensando: false, rival: rey).rival, .triste)
    }

    prueba("el relato nombra al rival") {
        let m = try mesa(nil, .blancas, "e2e4")
        try igual(m.relato(pensando: true, rival: "Trasto").titulo, "Trasto piensa…")
        try igual(m.relato(pensando: false, rival: "Trasto").titulo, "Le toca a Trasto")
        try igual(try mesa(nil, .blancas, "e2e4 e7e5").relato(pensando: false, rival: "Trasto").detalle, "Trasto jugó e5.")
        try igual(try mesa(nil, .blancas, "f2f3 e7e5 g2g4 d8h4").relato(pensando: false, rival: "Trasto").detalle, "Ganó Trasto.")
    }
}
