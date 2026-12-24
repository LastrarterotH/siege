import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// `Siege --dibujar <carpeta>`: la ventana en cada momento de una partida, dibujada a PNG sin abrir ventanas.
/// Sirve para mirar el diseño estado por estado y para las imágenes del README. El motor solo se arranca para
/// las muestras del repaso, que salen de una partida mirada de verdad; con `SIEGE_SOLO=repaso` se dibujan solo esas.
@MainActor
enum Muestras {
    /// A cuántos píxeles por punto se dibujan las muestras: 2 es una pantalla Retina. Con `SIEGE_ESCALA=1` salen
    /// como se ven en un monitor corriente, donde los trazos finos y los retratos chicos se juegan la nitidez.
    static let escala: CGFloat = {
        guard let texto = ProcessInfo.processInfo.environment["SIEGE_ESCALA"], let n = Double(texto), n >= 1, n <= 4 else { return 2 }
        return CGFloat(n)
    }()

    enum Falla: Error, CustomStringConvertible {
        case dibujo(String)
        var description: String {
            switch self { case .dibujo(let que): return "no pude dibujar \(que)" }
        }
    }

    /// El día de las muestras: siempre el mismo, para que el reto del día no cambie con la fecha en que se dibujan.
    /// Es el 7 de enero de 2026, cuando toca "Captura una pieza sin defensa".
    static let hoy = 6

    static func dibujar(en carpeta: URL) throws -> [URL] {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        var calendario = Calendar.current
        calendario.timeZone = .current
        let dia = calendario.date(from: DateComponents(year: 2026, month: 1, day: 1 + hoy, hour: 12)) ?? Date()
        ModeloApp.reloj = { dia }
        var escritos: [URL] = []
        func escribir(_ img: CGImage, _ nombre: String) throws {
            escritos.append(try guardar(img, en: carpeta.appendingPathComponent(nombre + ".png")))
        }

        if ProcessInfo.processInfo.environment["SIEGE_SOLO"] == "repaso" {
            try repaso(escribir)
            return escritos
        }
        if ProcessInfo.processInfo.environment["SIEGE_SOLO"] == "globos" {
            try globos(escribir)
            return escritos
        }

        // Recién abierta: te toca, con blancas.
        try escribir(mesa(ModeloApp()), "mesa-inicio")

        // Una pieza elegida: se ve la última jugada del rival, a dónde puede ir el alfil y qué puede capturar.
        let elegida = modelo("e2e4 e7e5 g1f3 b8c6 f1b5 a7a6")
        elegida.apretar(Casilla("b5")!)
        elegida.soltar(en: Casilla("b5")!)
        try escribir(mesa(elegida), "mesa-elegida")

        // El rival piensa.
        let pensando = modelo("e2e4")
        pensando.mostrarPensando()
        try escribir(mesa(pensando), "mesa-pensando")

        // En jaque.
        try escribir(mesa(modelo("e2e4 d7d5 e4d5 d8d5 b1c3 d5e5")), "mesa-jaque")

        // Una pieza en peligro: el caballo de e5 quedó atacado por un peón, el personaje se preocupa y la pieza lleva su aviso.
        try escribir(mesa(modelo("e2e4 e7e5 g1f3 b8c6 f3e5 d7d6", nivel: 2)), "mesa-peligro")

        // Capturó una pieza: él contento, el rival enojado y los puntos de la partida a la vista.
        let captura = modelo("e2e4 d7d5 e4d5 g8f6 f1b5 c8d7 b5d7", nivel: 4)
        captura.mostrarPensando()
        captura.mostrarChispa()
        try escribir(mesa(captura), "mesa-captura")

        // Los retos: contra Brida, con un caballo afuera y una captura de caballo ya lograda; y la pista de un reto,
        // que dice el personaje cuando se lo toca.
        let retos = modelo("g1f3 e7e5 f3e5 d7d6 e5f3 c8g4", nivel: 3)
        try escribir(mesa(retos), "mesa-retos")
        retos.mostrarPista(Retos.de(nivel: 3)[0])
        try escribir(mesa(retos), "mesa-pista")
        try escribir(mesa(retos, tamano: VentanaJuego.tamanoMinimo), "mesa-pista-minima")

        // El final, con su resumen: perder suma algo; ganar por primera vez trae el premio del rival y abre al siguiente.
        let mate = modelo("f2f3 e7e5 g2g4 d8h4", nivel: 2)
        mate.mostrarCierre()
        try escribir(mesa(mate), "mesa-mate")
        let ganaste = modelo("e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7", nivel: 1)
        ganaste.mostrarCierre()
        try escribir(mesa(ganaste), "mesa-ganaste")

        // El repaso de una partida terminada y el resumen con todo lo que puede traer.
        try repaso(escribir)

        // Con negras: el tablero se da vuelta.
        try escribir(mesa(modelo("e2e4", humano: .negras, nivel: 6)), "mesa-negras")

        // Coronar: las cuatro piezas para elegir.
        let corona = ModeloApp(mesa: Mesa(partida: Partida(desde: Posicion(fen: "1n2k3/P4ppp/8/8/8/8/5PPP/4K3 w - - 0 1")!)))
        corona.apretar(Casilla("a7")!)
        corona.apretar(Casilla("a8")!)
        try escribir(mesa(corona), "mesa-corona")
        let coronaNegras = ModeloApp(mesa: Mesa(partida: Partida(desde: Posicion(fen: "4k3/5ppp/8/8/8/8/2p2PPP/4K3 b - - 0 1")!),
                                                humano: .negras))
        coronaNegras.apretar(Casilla("c2")!)
        coronaNegras.apretar(Casilla("c1")!)
        try escribir(mesa(coronaNegras), "mesa-corona-negras")

        // Una partida avanzada, con la pregunta antes de dejarla.
        let larga = modelo("e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6a5 b3c2 c7c5 "
                           + "d2d4 d8c7 b1d2 c5d4 c3d4 a5c6 d2b3 a6a5 c1e3 a5a4 b3d2 c8d7 a1c1 c7b7 d2f1 f8e8 f1g3 e7f8", nivel: 7)
        try escribir(mesa(larga), "mesa-larga")
        larga.pedirNueva()
        try escribir(mesa(larga), "mesa-confirmar")
        try escribir(mesa(larga, tamano: VentanaJuego.tamanoMinimo), "mesa-confirmar-minima")

        // La ventana en su tamaño mínimo y en uno grande.
        try escribir(mesa(elegida, tamano: VentanaJuego.tamanoMinimo), "mesa-minima")
        try escribir(mesa(elegida, tamano: CGSize(width: 1280, height: 860)), "mesa-grande")

        // El castillo: recién llegado, con el asedio avanzado, con un rival todavía cerrado y con una partida a medias.
        try escribir(mesa(ModeloApp(nivel: 1, lugar: .castillo)), "castillo-inicio")
        let avance = ModeloApp(nivel: 4, perfil: perfilAvanzado(), personaje: personajeDeMuestra, lugar: .castillo)
        try escribir(mesa(avance), "castillo-avance")
        avance.elegido = 6
        try escribir(mesa(avance), "castillo-cerrado")
        let aMedias = ModeloApp(mesa: partida("e2e4 e7e5 g1f3 b8c6"), nivel: 4, perfil: perfilAvanzado(), personaje: personajeDeMuestra,
                                lugar: .castillo)
        try escribir(mesa(aMedias), "castillo-a-medias")
        try escribir(mesa(avance, tamano: VentanaJuego.tamanoMinimo), "castillo-minimo")
        try escribir(mesa(avance, tamano: CGSize(width: 1280, height: 860)), "castillo-grande")
        // Frente al jefe final, con los otros siete vencidos; y la partida contra él, cuando le acaban de dar jaque.
        var casiTodo = perfilAvanzado()
        for nivel in 4...7 { casiTodo.registrar(partidaGanada: true, nivel: nivel) }
        let final = ModeloApp(nivel: 8, perfil: casiTodo, personaje: personajeDeMuestra, lugar: .castillo)
        try escribir(mesa(final), "castillo-final")
        try escribir(mesa(final, tamano: VentanaJuego.tamanoMinimo), "castillo-final-minimo")
        let contraElJefe = modelo("e2e4 d7d5 e4d5 g8f6 f1b5", nivel: 8)
        contraElJefe.mostrarPensando()
        try escribir(mesa(contraElJefe), "mesa-final")
        try escribir(mesa(modelo("e2e4 e7e5", nivel: 8), tamano: VentanaJuego.tamanoMinimo), "mesa-final-minima")

        // El personaje: al crearlo por primera vez, y después con la tienda, probándose algo que alcanza y algo que es premio.
        try escribir(mesa(ModeloApp(nivel: 1, creado: false, lugar: .personaje)), "personaje-crear")
        try escribir(mesa(ModeloApp(nivel: 1, creado: false, lugar: .personaje), tamano: VentanaJuego.tamanoMinimo), "personaje-crear-minimo")
        try escribir(mesa(ModeloApp(nivel: 1, creado: false, lugar: .personaje), tamano: CGSize(width: 1280, height: 860)), "personaje-crear-grande")
        let dueno = ModeloApp(nivel: 4, perfil: perfilAvanzado(), personaje: personajeDeMuestra, lugar: .personaje)
        try escribir(vestidor(dueno, seccion: .sombrero, probando: Tienda.articulo("mago")), "personaje-tienda")
        try escribir(vestidor(dueno, seccion: .sombrero, probando: Tienda.articulo("corona-real")), "personaje-premio")
        try escribir(vestidor(dueno, seccion: .ropa, probando: nil), "personaje-trajes")
        // Mirando algo que lleva puesto: el único botón es el de quitárselo.
        try escribir(vestidor(dueno, seccion: .sombrero, probando: Tienda.articulo("gorro-bufon")), "personaje-puesto")
        try escribir(vestidor(dueno, seccion: .sombrero, probando: Tienda.articulo("gorra"), tamano: VentanaJuego.tamanoMinimo),
                     "personaje-minimo")

        // El álbum de medallas: con algunas ganadas y una racha de dos días, recién empezando, y en los otros tamaños.
        let album = ModeloApp(nivel: 4, perfil: perfilAvanzado(), personaje: personajeDeMuestra, lugar: .medallas)
        try escribir(mesa(album), "medallas")
        try escribir(mesa(album, tamano: VentanaJuego.tamanoMinimo), "medallas-minimo")
        try escribir(mesa(album, tamano: CGSize(width: 1280, height: 860)), "medallas-grande")
        try escribir(mesa(ModeloApp(nivel: 1, lugar: .medallas)), "medallas-vacio")
        var cumplido = perfilAvanzado()
        cumplido.cumplirElDia(hoy)
        try escribir(mesa(ModeloApp(nivel: 4, perfil: cumplido, personaje: personajeDeMuestra, lugar: .medallas)), "medallas-cumplido")
        try escribir(mesa(ModeloApp(nivel: 4, perfil: cumplido, personaje: personajeDeMuestra, lugar: .castillo)), "castillo-cumplido")
        // En la partida, con el reto del día logrado: el caballo capturó un peón que nadie defendía.
        try escribir(mesa(modelo("g1f3 e7e5 f3e5 d7d6 e5f3", nivel: 1)), "mesa-dia")

        // El reloj de torneo: elegirlo en el castillo, la partida con los dos relojes, el apuro y perder por tiempo.
        let conReloj = ModeloApp(nivel: 4, perfil: perfilAvanzado(), personaje: personajeDeMuestra, lugar: .castillo, ritmoElegido: .rapido)
        try escribir(mesa(conReloj), "castillo-reloj")
        try escribir(mesa(conReloj, tamano: VentanaJuego.tamanoMinimo), "castillo-reloj-minimo")
        let aMediasConReloj = ModeloApp(mesa: partida("e2e4 e7e5 g1f3 b8c6"), nivel: 4, perfil: perfilAvanzado(),
                                        personaje: personajeDeMuestra, lugar: .castillo, ritmoElegido: .clasico)
        try escribir(mesa(aMediasConReloj, tamano: VentanaJuego.tamanoMinimo), "castillo-reloj-a-medias")
        func aContraReloj(_ jugadas: String, _ r: Ritmo, blancas: Double, negras: Double, nivel: Int = 4) -> ModeloApp {
            var reloj = Reloj(r)
            reloj.correr(.blancas, reloj.restante(.blancas) - blancas)
            reloj.correr(.negras, reloj.restante(.negras) - negras)
            return ModeloApp(mesa: partida(jugadas), nivel: nivel, perfil: perfilAvanzado(), personaje: personajeDeMuestra, reloj: reloj)
        }
        let abierta = "e2e4 d7d5 e4d5 g8f6 f1b5 c8d7 b5d7 d8d7"
        try escribir(mesa(aContraReloj(abierta, .rapido, blancas: 792, negras: 881)), "mesa-reloj")
        try escribir(mesa(aContraReloj(abierta, .clasico, blancas: 5405, negras: 5480, nivel: 8), tamano: VentanaJuego.tamanoMinimo), "mesa-reloj-minima")
        try escribir(mesa(aContraReloj(abierta, .relampago, blancas: 14, negras: 171)), "mesa-reloj-apuro")
        let sinTiempo = aContraReloj(abierta, .relampago, blancas: 0, negras: 171)
        sinTiempo.perderPorTiempo()
        try escribir(mesa(sinTiempo), "mesa-reloj-perdida")

        // La bienvenida, sin brillo y con el brillo a medio camino.
        for (nombre, brillo) in [("bienvenida", nil), ("bienvenida-brillo", 0.5)] as [(String, Double?)] {
            let r = ImageRenderer(content: VistaBienvenida(brillo: brillo))
            r.scale = escala
            guard let img = r.cgImage else { throw Falla.dibujo("la bienvenida") }
            try escribir(img, nombre)
        }

        // El ícono y la hoja de piezas.
        guard let icono = DibujoMarca.iconoApp(lado: 512) else { throw Falla.dibujo("el ícono") }
        try escribir(icono, "icono")
        guard let hoja = DibujoMarca.hojaDePiezas(casilla: 200) else { throw Falla.dibujo("las piezas") }
        try escribir(hoja, "piezas")
        guard let personajes = DibujoPersonajes.hoja() else { throw Falla.dibujo("los personajes") }
        try escribir(personajes, "personajes")
        guard let rivales = DibujoPersonajes.hojaGrande() else { throw Falla.dibujo("los rivales") }
        try escribir(rivales, "rivales")
        return escritos
    }

    /// Una partida de 40 jugadas contra Pipo, jugada por dos niveles del motor (herramientas/repaso.sh 4 1 1014).
    /// Trae de todo: una jugada genial, errores graves de los dos, un mate que se escapó y el mate del final.
    static let partidaDeRepaso = "e2e3 a7a5 e3e4 g8f6 d2d3 a5a4 c1f4 b8c6 f1e2 d7d6 c2c3 h7h6 c3c4 g7g6 f4d2 f6d7 b1a3 h8g8 d2e3 e7e6 "
        + "d3d4 d7f6 d1c2 h6h5 g2g3 c8d7 c2d3 f8g7 a3c2 g8f8 a1c1 b7b6 e2f3 f6g4 f3g2 a8c8 b2b3 h5h4 d3d2 h4g3 f2g3 c6a5 g1f3 c8a8 "
        + "h2h3 g4f2 h1h2 a8a6 f3g5 g7h6 b3b4 a5c4 d2f2 a4a3 h3h4 d8e7 g5h3 e7d8 h4h5 c4e3 c2e3 c7c5 c1c2 a6a4 e4e5 d8e7 e3c4 c5d4 "
        + "f2d4 g6h5 h3f2 d6e5 c4d6 e7d6 d4d6 d7b5 f2e4 a4a8 e4f6"

    /// Esa partida ya jugada, vista con blancas.
    static var mesaDeRepaso: Mesa { partida(partidaDeRepaso) }

    /// Las muestras del repaso. El motor mira la partida de verdad; sin motor, solo sale el resumen que lo espera.
    private static func repaso(_ escribir: (CGImage, String) throws -> Void) throws {
        let m = modelo(partidaDeRepaso, nivel: 1)
        m.mostrarCierre()
        m.mostrarRepasoEnCamino(0.45)
        try escribir(mesa(m), "repaso-preparando")

        guard let ruta = Rival.rutaDelMotor() else { return }
        let motor = try Motor(ruta: ruta, hilos: 1, memoriaMB: Rival.memoriaMB)
        defer { motor.cerrar() }
        let jugada = m.mesa.partida
        guard let vistazos = try motor.repasar(jugada),
              let repaso = Repaso.armar(partida: jugada, vistazos: vistazos, humano: .blancas, rival: m.contrincante.nombreCorto)
        else { throw Falla.dibujo("el repaso") }

        // El resumen con el botón listo.
        m.mostrarRepaso(repaso)
        try escribir(mesa(m), "repaso-cierre")
        // 37. Cd6+, la genial; 24. Th2, un error grave propio; 23… Cf2, uno del rival; 39. Ce4, el mate que se escapó;
        // 11. d4, una jugada buena y nada más.
        for (nombre, indice) in [("repaso-genial", 72), ("repaso-error", 46), ("repaso-rival", 45), ("repaso-mate", 76), ("repaso-buena", 20)] {
            m.mostrarRepaso(repaso, jugada: indice)
            try escribir(mesa(m), nombre)
        }

        // El porqué de un letrero, abierto: el del peligro y el de la jugada que convenía.
        m.mostrarRepaso(repaso, jugada: 45, porque: 0)
        try escribir(mesa(m), "repaso-porque-peligro")
        m.mostrarRepaso(repaso, jugada: 46, porque: 0)
        try escribir(mesa(m), "repaso-porque")
        // Con SIEGE_PORQUES, además se escriben todos los de la partida: sirve para leerlos de corrido.
        if ProcessInfo.processInfo.environment["SIEGE_PORQUES"] != nil {
            for j in repaso.jugadas {
                for n in j.notas { print("\(j.indice / 2 + 1)\(j.bando == .blancas ? "." : "…") \(j.anotada) [\(n.texto)] \(n.porque)") }
            }
        }

        // La misma partida desde el otro lado: con negras, el tablero dado vuelta y la partida perdida.
        let perdida = modelo(partidaDeRepaso, humano: .negras, nivel: 4)
        perdida.mostrarCierre()
        guard let alReves = Repaso.armar(partida: jugada, vistazos: vistazos, humano: .negras, rival: perdida.contrincante.nombreCorto)
        else { throw Falla.dibujo("el repaso") }
        perdida.mostrarRepaso(alReves)
        try escribir(mesa(perdida), "repaso-cierre-perdida")
        perdida.mostrarRepaso(alReves, jugada: alReves.momentos.first ?? 0)
        try escribir(mesa(perdida), "repaso-negras")

        // Lo más apretado: la ventana mínima, la frase más larga de la partida y los nombres más largos que caben.
        let nombres = ModeloApp(mesa: partida(partidaDeRepaso), nivel: 8, perfil: Perfil(nombre: "Alex el Grande"),
                                personaje: personajeDeMuestra)
        nombres.mostrarCierre()
        guard let conNombres = Repaso.armar(partida: jugada, vistazos: vistazos, humano: .blancas, rival: nombres.contrincante.nombreCorto),
              let larga = conNombres.jugadas.max(by: { $0.frase.count < $1.frase.count })
        else { throw Falla.dibujo("el repaso") }
        nombres.mostrarRepaso(conNombres, jugada: larga.indice)
        try escribir(mesa(nombres, tamano: VentanaJuego.tamanoMinimo), "repaso-minimo")
        try escribir(mesa(nombres), "repaso-nombres")
        nombres.mostrarRepaso(conNombres, jugada: larga.indice, porque: conNombres.jugadas[larga.indice].notas.count - 1)
        try escribir(mesa(nombres, tamano: VentanaJuego.tamanoMinimo), "repaso-porque-minimo")
        // Un momento clave en la ventana mínima: el rótulo de arriba, la frase y la invitación tienen que caber.
        nombres.mostrarRepaso(conNombres, jugada: conNombres.momentos.first ?? 0)
        try escribir(mesa(nombres, tamano: VentanaJuego.tamanoMinimo), "repaso-momento-minimo")

        // El resumen más lleno que puede salir: todos los logros, con los dos premios del último rival o con un
        // premio y un rival nuevo. Sobre el tablero más chico tiene que caber entero.
        var logros = Marcador()
        logros.anotar([.captura(.peon), .captura(.dama), .jaque, .jaque, .enroque, .coronacion, .mate])
        for (nombre, nivel) in [("cierre-lleno-ultimo", 8), ("cierre-lleno", 7)] {
            var marcador = logros
            marcador.anotar([.victoria(nivel: nivel), .primeraVictoria(nivel: nivel), .sinDeshacer, .estrella, .estrella, .retoDelDia])
            // Con dos estrellas nuevas, una que ya tenía y un rango recién alcanzado: no cabe nada más.
            let cobrados = Retos.de(nivel: nivel).enumerated().map { i, reto in
                RetoCobrado(reto: reto, logrado: i != 0, nueva: i != 0, teniaEstrella: i == 0)
            }
            let lleno = Cierre(resultado: .victoria, marcador: marcador, premios: Tienda.premios(deNivel: nivel),
                               abierto: nivel < Elenco.todos.count ? nivel + 1 : nil, retos: cobrados, rangoNuevo: .leyenda,
                               retoDelDia: RetoDelDia.de(dia: hoy), racha: 3,
                               medallasNuevas: ["cazadama", "corona"].compactMap(Medallas.medalla))
            // Acaba de ganarle a ese rival, y antes a todos los anteriores: por eso el siguiente ya está abierto.
            var avance = Perfil(nombre: "Alex")
            for vencido in 1...nivel { avance.registrar(partidaGanada: true, nivel: vencido) }
            let quien = ModeloApp(mesa: partida(partidaDeRepaso), nivel: nivel, perfil: avance, personaje: personajeDeMuestra)
            quien.mostrarRepaso(repaso)
            for (sufijo, lado) in [("-minimo", Disposicion.ladoMinimo), ("", 600)] as [(String, CGFloat)] {
                let vista = VistaCierre(modelo: quien, cierre: lleno, fija: true)
                    .frame(width: lado, height: lado)
                    .background(Diseno.casillaOscura)
                    .environment(\.colorScheme, .light)
                let r = ImageRenderer(content: vista)
                r.scale = escala
                guard let img = r.cgImage else { throw Falla.dibujo("el resumen lleno") }
                try escribir(img, nombre + sufijo)
            }
        }
    }

    /// Con `SIEGE_SOLO=globos`: solo el tablero del repaso, en su tamaño más chico, de cada jugada de la partida de
    /// muestra que lleva algún globo, vista con blancas y con negras. Sirve para revisar de una vez dónde cae cada globo.
    private static func globos(_ escribir: (CGImage, String) throws -> Void) throws {
        guard let ruta = Rival.rutaDelMotor() else { return }
        let motor = try Motor(ruta: ruta, hilos: 1, memoriaMB: Rival.memoriaMB)
        defer { motor.cerrar() }
        let jugada = partida(partidaDeRepaso).partida
        guard let vistazos = try motor.repasar(jugada) else { throw Falla.dibujo("el repaso") }
        for humano in [Bando.blancas, .negras] {
            guard let repaso = Repaso.armar(partida: jugada, vistazos: vistazos, humano: humano, rival: "Pipo") else { throw Falla.dibujo("el repaso") }
            for repasada in repaso.jugadas where !repasada.notas.isEmpty {
                let vista = TableroRepaso(repaso: repaso, indice: repasada.indice, abajo: humano, lado: Disposicion.ladoMinimo, fija: true)
                    .environment(\.colorScheme, .light)
                let r = ImageRenderer(content: vista)
                r.scale = escala
                guard let img = r.cgImage else { throw Falla.dibujo("el tablero del repaso") }
                try escribir(img, String(format: "globos-%@-%02d", humano == .blancas ? "blancas" : "negras", repasada.indice))
            }
        }
    }

    /// Una mesa con las jugadas dadas ya hechas.
    private static func partida(_ jugadas: String, humano: Bando = .blancas) -> Mesa {
        var partida = Partida()
        for texto in jugadas.split(separator: " ") {
            if let j = Jugada(uci: String(texto)) { partida.jugar(j) }
        }
        return Mesa(partida: partida, humano: humano)
    }

    /// Un modelo sin motor, con las jugadas dadas ya hechas.
    private static func modelo(_ jugadas: String, humano: Bando = .blancas, nivel: Int = Nivel.porDefecto) -> ModeloApp {
        ModeloApp(mesa: partida(jugadas, humano: humano), nivel: nivel, perfil: Perfil(nombre: "Alex"), personaje: personajeDeMuestra)
    }

    /// Un personaje armado a gusto, para que las muestras no salgan todas con el de partida.
    private static let personajeDeMuestra = DibujoPersonajes.jugador.con {
        $0.peinado = .puntas
        $0.pelo = 0x23222A
        $0.piel = 0xE0A878
        $0.colorRopa = 0x2FAE68
    }

    /// Alguien que ya venció a los tres primeros rivales, juntó seis estrellas, compró un par de cosas y lleva puesto
    /// el gorro del bufón.
    private static func perfilAvanzado() -> Perfil {
        var p = Perfil(nombre: "Alex")
        p.sumar(680)
        for id in ["1-centro", "1-sacar", "1-jaque", "2-sola", "2-dama", "3-captura"] {
            if let reto = Retos.reto(id) { p.ganarEstrella(reto) }
        }
        for nivel in 1...3 {
            p.registrar(partidaGanada: true, nivel: nivel)
            for premio in Tienda.premios(deNivel: nivel) { p.ganarPremio(premio) }
        }
        for id in ["lentes", "gorra", "capa-roja"] {
            if let a = Tienda.articulo(id) { p.comprar(a) }
        }
        for id in ["gorro-bufon", "capa-roja"] {
            if let a = Tienda.articulo(id) { p.poner(a) }
        }
        // Cumplió el reto del día ayer y anteayer: lleva dos días de racha y hoy todavía no.
        p.cumplirElDia(hoy - 2)
        p.cumplirElDia(hoy - 1)
        for id in ["jaque", "enroque", "firme"] { p.ganarMedalla(id) }
        return p
    }

    private static func vestidor(_ modelo: ModeloApp, seccion: Categoria, probando: Articulo?,
                                 tamano: CGSize = VentanaJuego.tamanoInicial) throws -> CGImage {
        let vista = VistaVestidor(modelo: modelo, disposicion: Disposicion(tamano), fija: true, seccionInicial: seccion,
                                  probandoInicial: probando)
            .frame(width: tamano.width, height: tamano.height, alignment: .topLeading)
            .background(Color.white)
            .environment(\.colorScheme, .light)
        let r = ImageRenderer(content: vista)
        r.scale = escala
        guard let img = r.cgImage else { throw Falla.dibujo("el personaje") }
        return img
    }

    private static func mesa(_ modelo: ModeloApp, tamano: CGSize = VentanaJuego.tamanoInicial) throws -> CGImage {
        let r = ImageRenderer(content: VistaMesa(modelo: modelo, fija: true).frame(width: tamano.width, height: tamano.height))
        r.scale = escala
        guard let img = r.cgImage else { throw Falla.dibujo("la mesa") }
        return img
    }

    private static func guardar(_ img: CGImage, en url: URL) throws -> URL {
        guard let destino = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw Falla.dibujo(url.lastPathComponent) }
        CGImageDestinationAddImage(destino, img, nil)
        guard CGImageDestinationFinalize(destino) else { throw Falla.dibujo(url.lastPathComponent) }
        return url
    }
}
