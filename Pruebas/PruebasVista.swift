import Foundation
import CoreGraphics

/// Lo que la interfaz toma del núcleo: dónde cae cada casilla, cómo se reparte la ventana y qué se le dice a la persona.
func pruebasVista() {
    print("\nTablero, ventana y textos")

    prueba("cada casilla cae donde corresponde, con blancas o con negras abajo") {
        let a1 = try casilla("a1"), h8 = try casilla("h8")
        try igual(Tablero.rect(a1, lado: 800, abajo: .blancas), CGRect(x: 0, y: 700, width: 100, height: 100))
        try igual(Tablero.rect(h8, lado: 800, abajo: .blancas), CGRect(x: 700, y: 0, width: 100, height: 100))
        try igual(Tablero.rect(a1, lado: 800, abajo: .negras), CGRect(x: 700, y: 0, width: 100, height: 100))
        try igual(Tablero.rect(h8, lado: 800, abajo: .negras), CGRect(x: 0, y: 700, width: 100, height: 100))
    }

    prueba("un punto dentro de una casilla devuelve esa casilla") {
        for abajo in Bando.allCases {
            for i in 0..<64 {
                let c = Casilla(i)
                for lado in [496.0, 600.0, 813.0] as [CGFloat] {
                    let r = Tablero.rect(c, lado: lado, abajo: abajo)
                    for p in [CGPoint(x: r.midX, y: r.midY), CGPoint(x: r.minX + 0.5, y: r.minY + 0.5),
                              CGPoint(x: r.maxX - 0.5, y: r.maxY - 0.5)] {
                        try igual(Tablero.casilla(en: p, lado: lado, abajo: abajo), c)
                    }
                    try igual(Tablero.centro(c, lado: lado, abajo: abajo), CGPoint(x: r.midX, y: r.midY))
                }
            }
        }
    }

    prueba("un punto fuera del tablero no es ninguna casilla") {
        for p in [CGPoint(x: -1, y: 10), CGPoint(x: 10, y: -1), CGPoint(x: 600, y: 10), CGPoint(x: 10, y: 600)] {
            try esperar(Tablero.casilla(en: p, lado: 600, abajo: .blancas) == nil)
        }
        try esperar(Tablero.casilla(en: CGPoint(x: 5, y: 5), lado: 0, abajo: .blancas) == nil)
    }

    prueba("las piezas para coronar se ofrecen desde la casilla de llegada hacia el centro") {
        try igual(Tablero.casillasDeCorona(en: try casilla("a8")).map(\.nombre), ["a8", "a7", "a6", "a5"])
        try igual(Tablero.casillasDeCorona(en: try casilla("c1")).map(\.nombre), ["c1", "c2", "c3", "c4"])
        try igual(Tablero.piezasDeCorona, [.dama, .torre, .alfil, .caballo])
    }

    prueba("la ventana reparte tablero y panel sin que se toquen") {
        let inicial = Disposicion(Disposicion.tamano(lado: 600))
        try igual(inicial.tablero, CGRect(x: 24, y: 24, width: 600, height: 600))
        try igual(inicial.panel, CGRect(x: 648, y: 24, width: Disposicion.anchoPanel, height: 600))
        for tamano in [Disposicion.tamano(lado: Disposicion.ladoMinimo), CGSize(width: 1280, height: 860), CGSize(width: 2000, height: 700),
                       CGSize(width: 900, height: 1400), CGSize(width: 1003, height: 777)] {
            let d = Disposicion(tamano)
            try esperar(d.tablero.width == d.tablero.height)
            try esperar(d.tablero.width.truncatingRemainder(dividingBy: 8) == 0, "lado \(d.tablero.width)")
            try esperar(d.tablero.width >= Disposicion.ladoMinimo)
            try esperar(d.tablero.minX >= Disposicion.margen && d.tablero.minY >= Disposicion.margen)
            try esperar(d.panel.minX == d.tablero.maxX + Disposicion.margen)
            try esperar(d.panel.maxX <= tamano.width - Disposicion.margen + 0.5, "\(tamano): panel hasta \(d.panel.maxX)")
            try esperar(d.tablero.maxY <= tamano.height - Disposicion.margen + 0.5, "\(tamano): tablero hasta \(d.tablero.maxY)")
        }
        // En una ventana ancha, el conjunto queda centrado.
        let ancha = Disposicion(CGSize(width: 2000, height: 700))
        try cerca(Double(ancha.tablero.minX), Double(2000 - ancha.panel.maxX), 1)
    }

    prueba("los textos de estado dicen de quién es el turno") {
        var m = Mesa()
        try igual(m.relato(pensando: false), Relato(titulo: "Te toca", detalle: "Juegas con blancas: mueve una pieza."))
        m.apretar(try casilla("e2")); m.apretar(try casilla("e4"))
        try igual(m.relato(pensando: true), Relato(titulo: "Siege piensa…", detalle: ""))
        try igual(m.relato(pensando: false).titulo, "Le toca a Siege")
        m.jugarMotor(try jugada("e7e5"))
        try igual(m.relato(pensando: false), Relato(titulo: "Te toca", detalle: "Siege jugó e5."))
        let negras = Mesa(humano: .negras)
        try igual(negras.relato(pensando: true), Relato(titulo: "Siege piensa…", detalle: "Abre Siege, con blancas."))
    }

    prueba("los textos de estado avisan el jaque y la coronación") {
        var m = Mesa()
        for (mia, suya) in [("e2e4", "d7d5"), ("e4d5", "d8d5"), ("b1c3", "d5e5")] {
            let j = try jugada(mia)
            m.apretar(j.desde); m.apretar(j.hasta)
            m.jugarMotor(try jugada(suya))
        }
        try igual(m.relato(pensando: false), Relato(titulo: "Te toca", detalle: "Estás en jaque."))
        // Tapar el jaque con el alfil y recibir otra jugada.
        m.apretar(try casilla("f1")); m.apretar(try casilla("e2"))
        try igual(m.relato(pensando: true).titulo, "Siege piensa…")

        var corona = Mesa(partida: Partida(desde: try posicion("1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1")))
        // El peón captura en b8: la dama que sale de ahí da jaque por la fila.
        corona.apretar(try casilla("a7")); corona.apretar(try casilla("b8"))
        try igual(corona.relato(pensando: false), Relato(titulo: "Elige la pieza", detalle: "Tu peón llegó al final."))
        corona.coronar(.dama)
        try igual(corona.relato(pensando: true), Relato(titulo: "Siege piensa…", detalle: "Le diste jaque."))
    }

    prueba("los textos de estado cuentan cómo terminó") {
        var pierde = Mesa()
        for (mia, suya) in [("f2f3", "e7e5"), ("g2g4", "d8h4")] {
            let j = try jugada(mia)
            pierde.apretar(j.desde); pierde.apretar(j.hasta)
            pierde.jugarMotor(try jugada(suya))
        }
        try igual(pierde.relato(pensando: false), Relato(titulo: "Jaque mate", detalle: "Ganó Siege.", terminada: true))

        var gana = Mesa(humano: .negras)
        for (suya, mia) in [("f2f3", "e7e5"), ("g2g4", "d8h4")] {
            gana.jugarMotor(try jugada(suya))
            let j = try jugada(mia)
            gana.apretar(j.desde); gana.apretar(j.hasta)
        }
        try igual(gana.relato(pensando: false), Relato(titulo: "Jaque mate", detalle: "Ganaste.", terminada: true))

        var ahogado = Mesa(partida: Partida(desde: try posicion("7k/8/4Q1K1/8/8/8/8/8 w - - 0 1")))
        ahogado.apretar(try casilla("e6")); ahogado.apretar(try casilla("f7"))
        let r = ahogado.relato(pensando: false)
        try esperar(r.titulo == "Tablas" && r.terminada && r.detalle.contains("ahogado"))
    }

    prueba("cada nivel se describe con su número") {
        for nivel in Nivel.todos {
            try esperar(nivel.descripcion.hasPrefix("Nivel \(nivel.numero): "), nivel.descripcion)
            if case .elo(let elo, _) = nivel.modo { try esperar(nivel.descripcion.contains("Elo \(elo)"), nivel.descripcion) }
        }
    }
}
