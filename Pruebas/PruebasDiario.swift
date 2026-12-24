import Foundation

/// El reto del día con su racha, las medallas y las piezas capturadas.
func pruebasDiario() {
    print("\nReto del día, medallas y capturas")

    func partidaDe(_ jugadas: String, desde fen: String? = nil, linea: Int = #line) throws -> Partida {
        var p = try fen.map { Partida(desde: try posicion($0, linea: linea)) } ?? Partida()
        for texto in jugadas.split(separator: " ") {
            guard p.jugar(try jugada(String(texto), linea: linea)) else { throw Falla(description: "línea \(linea): \(texto) no es legal") }
        }
        return p
    }
    let pastor = "e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7"
    /// El día en que toca ese reto.
    func diaDe(_ id: String) -> Int { (0..<RetoDelDia.lista.count).first { RetoDelDia.de(dia: $0).id == id } ?? -1 }

    prueba("los días se cuentan desde el 1 de enero de 2026, en la hora del Mac") {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Santiago")!
        func fecha(_ a: Int, _ m: Int, _ d: Int, _ h: Int) -> Date { cal.date(from: DateComponents(year: a, month: m, day: d, hour: h))! }
        try igual(Dia.numero(de: fecha(2026, 1, 1, 9), calendario: cal), 0)
        try igual(Dia.numero(de: fecha(2026, 1, 2, 0), calendario: cal), 1)
        try igual(Dia.numero(de: fecha(2026, 12, 19, 23), calendario: cal), 352)
        try igual(Dia.numero(de: fecha(2027, 1, 1, 0), calendario: cal), 365)
    }

    prueba("cada día toca un reto: en veinte días pasan todos y dos días seguidos nunca repiten") {
        let n = RetoDelDia.lista.count
        try igual(Set((0..<n).map { RetoDelDia.de(dia: $0).id }).count, n)
        for d in 0..<60 { try esperar(RetoDelDia.de(dia: d).id != RetoDelDia.de(dia: d + 1).id) }
        try igual(RetoDelDia.de(dia: 5), RetoDelDia.de(dia: 5 + n))
        try igual(Set(RetoDelDia.lista.map(\.id)).count, n)
        for r in RetoDelDia.lista {
            try esperar(r.id.hasPrefix("dia-") && Retos.reto(r.id) == nil, r.id)
            try esperar(r.texto.count <= 38 && r.pista.count <= 60, r.texto)
            for texto in [r.texto, r.pista] {
                try esperar(!texto.contains("—") && !texto.contains("–") && !texto.lowercased().contains("criterio")
                            && !texto.lowercased().contains("sentido"), texto)
            }
        }
    }

    prueba("la racha suma días seguidos, no cuenta dos veces el mismo día y se corta si se salta uno") {
        var p = Perfil(nombre: "")
        try igual(p.racha(hoy: 100), 0)
        try igual(p.cumplirElDia(100), true)
        try igual(p.cumplirElDia(100), false)
        try igual(p.racha(hoy: 100), 1)
        try igual(p.racha(hoy: 101), 1)
        try igual(p.cumplirElDia(101), true)
        try igual(p.cumplirElDia(102), true)
        try igual(p.racha(hoy: 102), 3)
        try igual(p.racha(hoy: 104), 0)
        try igual(p.cumplirElDia(105), true)
        try igual(p.racha(hoy: 105), 1)
        try igual(p.mejorRacha, 3)
        try esperar(p.cumplioElDia(105) && !p.cumplioElDia(104))
    }

    prueba("cobrar una partida con el reto del día cumplido da 50 puntos, una sola vez en el día") {
        let hoy = diaDe("dia-jaque-dama")
        try esperar(hoy >= 0)
        let mate = try partidaDe(pastor)
        var p = Perfil(nombre: "")
        guard let c = p.cobrar(mate, humano: .blancas, nivel: 1, deshizo: false, hoy: hoy) else { throw Falla(description: "no cobró") }
        try igual(c.retoDelDia?.id, "dia-jaque-dama")
        try igual(c.racha, 1)
        try igual(c.marcador.logros.filter { $0 == .retoDelDia }.count, 1)
        try igual(Logro.retoDelDia.puntos, RetoDelDia.puntos)
        guard let otra = p.cobrar(mate, humano: .blancas, nivel: 1, deshizo: false, hoy: hoy) else { throw Falla(description: "no cobró") }
        try igual(otra.retoDelDia, nil)
        try esperar(!otra.marcador.logros.contains(.retoDelDia))
        // Otro día, con otro reto que no se cumplió, tampoco.
        guard let manana = p.cobrar(mate, humano: .blancas, nivel: 1, deshizo: false, hoy: hoy + 1) else { throw Falla(description: "no cobró") }
        try igual(manana.retoDelDia, nil)
        try igual(manana.racha, 1)
        // Sin día, como en las pruebas viejas, no se mira.
        var sin = Perfil(nombre: "")
        try igual(sin.cobrar(mate, humano: .blancas, nivel: 1, deshizo: false)?.retoDelDia, nil)
    }

    prueba("las medallas de una partida se ganan al cobrarla, y las de contar se tienen solas") {
        var p = Perfil(nombre: "")
        try igual(p.medallas, [])
        guard let c = p.cobrar(try partidaDe(pastor), humano: .blancas, nivel: 1, deshizo: false) else { throw Falla(description: "no cobró") }
        // El mate del pastor: primera partida, primer jaque, primer mate y sin deshacer. No hubo enroque ni dama capturada.
        try igual(c.medallasNuevas.map(\.id), ["primera", "jaque", "mate", "firme"])
        guard let otra = p.cobrar(try partidaDe(pastor), humano: .blancas, nivel: 1, deshizo: true) else { throw Falla(description: "no cobró") }
        try igual(otra.medallasNuevas, [])
        // Con negras: el mate del loco.
        guard let loco = p.cobrar(try partidaDe("f2f3 e7e5 g2g4 d8h4"), humano: .negras, nivel: 1, deshizo: true) else { throw Falla(description: "no cobró") }
        try igual(loco.medallasNuevas.map(\.id), ["negras"])
        // Perder no quita nada ni da medallas de ganar.
        guard let perdida = p.cobrar(try partidaDe("f2f3 e7e5 g2g4 d8h4"), humano: .blancas, nivel: 1, deshizo: false)
        else { throw Falla(description: "no cobró") }
        try igual(perdida.medallasNuevas, [])
        // Capturar la dama cuenta aunque la partida se pierda: la regla mira solo si se capturó.
        let cazada = PartidaTerminada(partida: try partidaDe("e2e4 d7d5 e4d5 d8d5 b1c3 d5e5 g1e2 e5e4 c3e4"), humano: .blancas, deshizo: false)
        guard let cazadama = Medallas.medalla("cazadama"), case .partida(let paso) = cazadama.como else { throw Falla(description: "falta") }
        try esperar(paso(cazada))
        try esperar(!paso(PartidaTerminada(partida: try partidaDe(pastor), humano: .blancas, deshizo: false)))
        try igual(p.medallas, ["primera", "jaque", "mate", "firme", "negras"])
    }

    prueba("las medallas de contar salen del perfil, también de uno guardado con una versión vieja") {
        let viejo = #"{"nombre":"Alex","partidas":12,"victorias":6,"vencidos":[1,2,3,4],"estrellas":[],"puntos":0,"comprados":[],"puestos":{}}"#
        guard let p = Perfil(datos: Data(viejo.utf8)) else { throw Falla(description: "no abrió") }
        try igual(p.medallas, ["primera", "mate", "diez", "cinco", "medio"])
        try igual(p.racha(hoy: 10), 0)
        // Y lo nuevo se guarda y vuelve igual.
        var q = p
        q.cumplirElDia(10)
        q.ganarMedalla("cazadama")
        q.ganarMedalla("no-existe")
        guard let datos = q.datos, let r = Perfil(datos: datos) else { throw Falla(description: "no guardó") }
        try igual(r, q)
        try igual(r.racha(hoy: 11), 1)
        try esperar(r.medallas.contains("cazadama") && !r.medallas.contains("no-existe"))
    }

    prueba("quince medallas con nombre, texto e identificador sin repetir") {
        try igual(Medallas.todas.count, 15)
        try igual(Set(Medallas.todas.map(\.id)).count, 15)
        for m in Medallas.todas {
            try esperar(m.nombre.count <= 20 && m.texto.count <= 48 && m.texto.hasSuffix("."), m.nombre)
        }
    }

    prueba("las piezas capturadas de cada lado, en orden, y la ventaja de material") {
        let p = try partidaDe("e2e4 d7d5 e4d5 d8d5 b1c3 d5a2 a1a2")
        try igual(p.capturadas(por: .blancas), [.peon, .dama])
        try igual(p.capturadas(por: .negras), [.peon, .peon])
        try igual(p.ventaja(de: .blancas), 8)
        try igual(p.ventaja(de: .negras), -8)
        // Al paso cuenta como peón.
        let alPaso = try partidaDe("e2e4 a7a6 e4e5 d7d5 e5d6")
        try igual(alPaso.capturadas(por: .blancas), [.peon])
        try igual(Partida().capturadas(por: .blancas), [])
    }
}
