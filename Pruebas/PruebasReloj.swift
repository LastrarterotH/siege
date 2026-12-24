import Foundation

/// El reloj de torneo: los ritmos oficiales, cómo corre y qué pasa cuando se acaba el tiempo.
func pruebasReloj() {
    print("\nReloj de torneo")

    prueba("los tres ritmos oficiales, con los segundos por jugada desde la primera") {
        try igual(Reloj(.clasico).restante(.blancas), 90 * 60 + 30)
        try igual(Reloj(.rapido).restante(.negras), 15 * 60 + 10)
        try igual(Reloj(.relampago).restante(.blancas), 3 * 60 + 2)
    }

    prueba("cada bando gasta solo su tiempo y suma sus segundos al jugar") {
        var r = Reloj(.rapido)
        r.correr(.blancas, 60)
        try igual(r.restante(.blancas), 850)
        try igual(r.restante(.negras), 910)
        r.completar(.blancas)
        try igual(r.restante(.blancas), 860)
        try igual(r.restante(.negras), 910)
        r.correr(.negras, -5)
        try igual(r.restante(.negras), 910)
        r.correr(.negras, 5000)
        try esperar(r.cayo(.negras) && !r.cayo(.blancas) && r.restante(.negras) == 0)
    }

    prueba("en el clásico, la jugada 40 suma media hora, una sola vez y solo a quien la hizo") {
        var r = Reloj(.clasico)
        for _ in 0..<39 { r.completar(.blancas) }
        try igual(r.restante(.blancas), 5400 + 30 * 40)
        r.completar(.blancas)
        try igual(r.restante(.blancas), 5400 + 30 * 41 + 1800)
        r.completar(.blancas)
        try igual(r.restante(.blancas), 5400 + 30 * 42 + 1800)
        try igual(r.restante(.negras), 5430)
        var rapido = Reloj(.rapido)
        for _ in 0..<40 { rapido.completar(.blancas) }
        try igual(rapido.restante(.blancas), 900 + 10 * 41)
    }

    prueba("el reloj se lee como el de un torneo, y el 0:00 sale recién cuando se acabó") {
        try igual(Reloj.texto(5430), "1:30:30")
        try igual(Reloj.texto(910), "15:10")
        try igual(Reloj.texto(9), "0:09")
        try igual(Reloj.visibles(0.05), 1)
        try igual(Reloj.visibles(0), 0)
    }

    prueba("el reloj se guarda y vuelve igual, con sus jugadas contadas") {
        var r = Reloj(.clasico)
        for _ in 0..<39 { r.completar(.negras) }
        r.correr(.negras, 12.5)
        var s = try JSONDecoder().decode(Reloj.self, from: JSONEncoder().encode(r))
        try igual(s, r)
        s.completar(.negras)
        try igual(s.restante(.negras), r.restante(.negras) + 1830)
    }

    prueba("quien se queda sin tiempo pierde, y la partida no sigue") {
        var p = Partida()
        try esperar(p.jugar(try jugada("e2e4")))
        p.caerBandera(.negras)
        try igual(p.final, .tiempo(ganador: .blancas))
        try igual(p.final?.ganador, .blancas)
        try esperar(p.jugables.isEmpty && !p.jugar(try jugada("e7e5")))
        p.caerBandera(.blancas)
        try igual(p.final, .tiempo(ganador: .blancas))
        // Guardada y vuelta a abrir, sigue perdida por tiempo; una guardada sin bandera sigue en curso.
        let datos = try JSONEncoder().encode(p.guardada)
        try igual(Partida(try JSONDecoder().decode(Partida.Guardada.self, from: datos))?.final, .tiempo(ganador: .blancas))
        let vieja = Data(#"{"fen":"\#(Posicion.inicial.fen)","jugadas":["e2e4"]}"#.utf8)
        try igual(Partida(try JSONDecoder().decode(Partida.Guardada.self, from: vieja))?.enCurso, true)
    }

    prueba("si el otro ya no puede dar mate de ninguna manera, son tablas") {
        func final(_ fen: String, cae: Bando) throws -> Final? {
            var p = Partida(desde: try posicion(fen))
            p.caerBandera(cae)
            return p.final
        }
        // Rey solo contra dama: si cae quien tiene la dama, tablas; si cae el rey solo, pierde.
        try igual(try final("4k3/8/8/8/8/8/8/Q3K3 w - - 0 1", cae: .blancas), .tiempoSinMate(cayo: .blancas))
        try igual(try final("4k3/8/8/8/8/8/8/Q3K3 w - - 0 1", cae: .negras), .tiempo(ganador: .blancas))
        // Un caballo contra una dama no da mate; contra una torre o un peón, sí puede.
        try igual(try final("4k1n1/8/8/8/8/8/8/Q3K3 w - - 0 1", cae: .blancas), .tiempoSinMate(cayo: .blancas))
        try igual(try final("4k1n1/8/8/8/8/8/8/R3K3 w - - 0 1", cae: .blancas), .tiempo(ganador: .negras))
        try igual(try final("4k1n1/8/8/8/8/8/P7/4K3 w - - 0 1", cae: .blancas), .tiempo(ganador: .negras))
        // Un alfil: contra una torre no; contra un alfil del otro color, un caballo o un peón, sí.
        try igual(try final("2b1k3/8/8/8/8/8/8/R3K3 w - - 0 1", cae: .blancas), .tiempoSinMate(cayo: .blancas))
        try igual(try final("2b1k3/8/8/8/8/8/8/R1B1K3 w - - 0 1", cae: .blancas), .tiempo(ganador: .negras))
        try igual(try final("2b1k3/8/8/8/8/8/8/RN2K3 w - - 0 1", cae: .blancas), .tiempo(ganador: .negras))
        // Un peón siempre puede coronar.
        try igual(try final("4k3/p7/8/8/8/8/8/Q3K3 w - - 0 1", cae: .blancas), .tiempo(ganador: .negras))
    }

    prueba("ganar por tiempo es ganar, pero no es jaque mate") {
        var m = Mesa()
        try esperar(m.apretar(try casilla("e2")) == nil)
        try esperar(m.apretar(try casilla("e4")) != nil)
        m.caerBandera(.negras)
        var perfil = Perfil(nombre: "")
        guard let c = perfil.cobrar(m.partida, humano: .blancas, nivel: 8, deshizo: false) else { throw Falla(description: "no cobró") }
        try igual(c.resultado, .victoria)
        try esperar(perfil.vencidos.contains(8) && c.marcador.logros.contains(.victoria(nivel: 8)))
        try esperar(!c.marcador.logros.contains(.mate))
        try igual(Retos.reto("8-jefe")?.estado(en: m.partida, humano: .blancas), .fallado)
        try igual(Retos.reto("8-firme")?.estado(en: m.partida, humano: .blancas), .logrado)
        try igual(m.relato(pensando: false, rival: "Pipo").titulo, "Se acabó el tiempo")
        try esperar(m.dichoDelJugador().contains("tiempo"))
        try igual(m.momento(pensando: false), .perdio)
        // Y del otro lado: perder por tiempo.
        var d = Mesa()
        d.caerBandera(.blancas)
        try igual(perfil.cobrar(d.partida, humano: .blancas, nivel: 1, deshizo: false)?.resultado, .derrota)
        try igual(d.momento(pensando: false), .gano)
    }
}
