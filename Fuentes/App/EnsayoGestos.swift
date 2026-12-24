import AppKit
import SwiftUI

/// `Siege --gestos`: ensaya una partida de verdad sin tocar el mouse. La app arma su ventana real (invisible), arranca el
/// motor, se manda a sí misma los clics y los arrastres tal como llegarían del sistema, y comprueba qué pasó en el tablero.
/// No pide permisos, no mueve el cursor y no guarda nada.
@MainActor
enum EnsayoGestos {
    /// El modelo cuya ventana anota dónde quedó cada botón, y esos marcos, medidos desde arriba a la izquierda.
    static weak var observado: ModeloApp?
    static var marcos: [String: CGRect] = [:]
    /// Lo que el tablero del repaso tiene a la vista: qué posición, qué jugada marcada y cuánto de ella ha salido.
    /// Y todos los estados por los que fue pasando, en orden.
    static var tablero: TableroRepaso.Estado?
    static var historia: [TableroRepaso.Estado] = []

    static func correr() -> Bool {
        setvbuf(stdout, nil, _IOLBF, 0)
        // En el ensayo nada suena: solo se anota qué se habría tocado.
        Sonidos.mudo = true
        // Un día fijo: el 7 de enero de 2026, cuando el reto del día es "Captura una pieza sin defensa".
        let diaDelEnsayo = Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 7, hour: 12)) ?? Date()
        ModeloApp.reloj = { diaDelEnsayo }
        var fallas = 0
        func anotar(_ bien: Bool, _ texto: String, _ detalle: String = "") {
            print((bien ? "  ok    " : "  FALLA ") + texto + (detalle.isEmpty ? "" : "   " + detalle))
            if !bien { fallas += 1 }
        }
        func pasar(_ segundos: Double) { RunLoop.main.run(until: Date().addingTimeInterval(segundos)) }
        /// Espera hasta que se cumpla la condición o pase el plazo.
        func hasta(_ plazo: Double, _ condicion: () -> Bool) -> Bool {
            let limite = Date().addingTimeInterval(plazo)
            while !condicion(), Date() < limite { pasar(0.03) }
            return condicion()
        }

        print("Ensayo de una partida con gestos. No se mueve el mouse ni se guarda nada.")
        guard let ruta = Rival.rutaDelMotor() else {
            print("  FALLA no encontré el motor")
            return false
        }
        let rival = Rival(ruta: ruta)
        defer { rival.cerrar() }

        /// Una ventana invisible con la mesa de verdad.
        func armar(_ modelo: ModeloApp) -> (NSWindow, AnfitrionMesa) {
            let tamano = VentanaJuego.tamanoInicial
            let vista = AnfitrionMesa(rootView: VistaMesa(modelo: modelo))
            vista.sizingOptions = []
            // La misma ventana que la de verdad: ofrece sus teclas al repaso antes de repartirlas.
            let ventana = VentanaConTeclas(contentRect: NSRect(origin: .zero, size: tamano), styleMask: [.borderless],
                                           backing: .buffered, defer: false)
            ventana.alTeclear = { [weak modelo] evento in
                MainActor.assumeIsolated { modelo.map { VentanaJuego.teclaDelRepaso(evento, en: $0) } ?? false }
            }
            ventana.isReleasedWhenClosed = false
            ventana.alphaValue = 0                  // no se ve
            ventana.ignoresMouseEvents = true       // el mouse de verdad la atraviesa
            ventana.hasShadow = false
            vista.frame = NSRect(origin: .zero, size: tamano)
            ventana.contentView = vista
            ventana.orderFrontRegardless()
            vista.layoutSubtreeIfNeeded()
            pasar(0.3)
            return (ventana, vista)
        }

        var numero = 0
        /// Un evento de mouse en un punto de la ventana, medido desde su esquina de arriba a la izquierda.
        func mandar(_ ventana: NSWindow, _ vista: NSView, _ tipo: NSEvent.EventType, _ p: CGPoint) {
            numero += 1
            let enVista = vista.isFlipped ? p : CGPoint(x: p.x, y: vista.bounds.height - p.y)
            guard let e = NSEvent.mouseEvent(with: tipo, location: vista.convert(enVista, to: nil), modifierFlags: [],
                                             timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: ventana.windowNumber,
                                             context: nil, eventNumber: numero, clickCount: 1,
                                             pressure: tipo == .leftMouseUp ? 0 : 1) else { return }
            ventana.sendEvent(e)
        }

        let disposicion = Disposicion(VentanaJuego.tamanoInicial)
        let lado = disposicion.tablero.width

        // MARK: Lo que cuesta moverse

        // Con `SIEGE_SOLO=costo` solo se mide cuánto procesador gasta la app en lo que se mueve solo: el estandarte que
        // ondea en el castillo, la celebración de una jugada y el papel picado de una victoria, comparados con una partida
        // quieta. Es el gasto de la app; el del sistema al pintar no entra. Se comparan tramos de una misma corrida.
        if ProcessInfo.processInfo.environment["SIEGE_SOLO"] == "costo" {
            print("\nLo que cuesta moverse")
            func gasto(_ segundos: Double) -> Double {
                func usado() -> Double {
                    var u = rusage()
                    getrusage(RUSAGE_SELF, &u)
                    return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1_000_000
                }
                let antes = usado()
                pasar(segundos)
                return (usado() - antes) / segundos * 100
            }
            func porciento(_ x: Double) -> String { String(format: "%.1f %% de un núcleo", x) }
            let sinVentana = gasto(3)
            print("  sin ninguna ventana: \(porciento(sinVentana))")
            let quieta = ModeloApp(nivel: 1, rival: nil, lugar: .partida)
            let (ventanaCosto, _) = armar(quieta)
            pasar(1)
            let enPartida = gasto(4)
            print("  una partida quieta: \(porciento(enPartida))")
            quieta.irAlCastillo()
            pasar(1)
            let enCastillo = gasto(4)
            print("  el castillo, con su estandarte ondeando: \(porciento(enCastillo))")
            // Con `SIEGE_FOTO=<archivo>` se guarda el castillo tal como lo arma la ventana de verdad, con el estandarte
            // que ondea: las muestras dibujadas no pasan por ahí.
            if let destino = ProcessInfo.processInfo.environment["SIEGE_FOTO"], let vista = ventanaCosto.contentView,
               let foto = vista.bitmapImageRepForCachingDisplay(in: vista.bounds) {
                vista.cacheDisplay(in: vista.bounds, to: foto)
                try? foto.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: destino))
                print("  foto del castillo: \(destino)")
            }
            ventanaCosto.orderOut(nil)

            /// Lo que gasta la app en los segundos que siguen a una jugada hecha en esa posición.
            func jugada(_ desde: String, _ hasta: String, en fen: String, durante segundos: Double) -> Double {
                let modelo = ModeloApp(mesa: Mesa(partida: Partida(desde: Posicion(fen: fen)!)), nivel: 3, rival: nil, lugar: .partida)
                let (ventana, _) = armar(modelo)
                pasar(1)
                modelo.apretar(Casilla(desde)!)
                modelo.apretar(Casilla(hasta)!)
                let costo = gasto(segundos)
                ventana.orderOut(nil)
                return costo
            }
            // Un peón que puede avanzar o capturar; una dama que ahoga al rey o le da mate.
            let peones = "4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1"
            let finales = "7k/4Q3/8/8/8/8/8/K5R1 w - - 0 1"
            print("  el segundo que sigue a una jugada tranquila: \(porciento(jugada("e4", "e5", en: peones, durante: 1.2)))")
            print("  el segundo que sigue a una captura, con sus chispas y sus puntos: \(porciento(jugada("e4", "d5", en: peones, durante: 1.2)))")
            print("  los tres segundos de un resumen sin papel picado (tablas): \(porciento(jugada("e7", "f7", en: finales, durante: 3.4)))")
            print("  los tres segundos de un resumen con papel picado (victoria): \(porciento(jugada("e7", "g7", en: finales, durante: 3.4)))")
            let quieto = ModeloApp(mesa: Mesa(partida: Partida(desde: Posicion(fen: finales)!)), nivel: 3, rival: nil, lugar: .partida)
            let (ventanaFinal, _) = armar(quieto)
            quieto.apretar(Casilla("e7")!)
            quieto.apretar(Casilla("g7")!)
            pasar(5)
            print("  el resumen de la victoria, ya sin papel picado: \(porciento(gasto(4)))")
            ventanaFinal.orderOut(nil)
            return true
        }

        // MARK: Una partida con blancas

        let modelo = ModeloApp(rival: rival)
        modelo.esperaMinima = 0.05
        let (ventana, vista) = armar(modelo)
        modelo.arrancar()

        /// El centro de una casilla en la ventana.
        func punto(_ nombre: String, abajo: Bando) -> CGPoint {
            let c = Tablero.centro(Casilla(nombre)!, lado: lado, abajo: abajo)
            return CGPoint(x: disposicion.tablero.minX + c.x, y: disposicion.tablero.minY + c.y)
        }
        func clic(_ nombre: String, abajo: Bando = .blancas) {
            let p = punto(nombre, abajo: abajo)
            mandar(ventana, vista, .leftMouseDown, p)
            pasar(0.03)
            mandar(ventana, vista, .leftMouseUp, p)
            pasar(0.06)
        }
        func arrastrar(_ desde: String, _ hasta: String, abajo: Bando = .blancas) {
            let a = punto(desde, abajo: abajo), b = punto(hasta, abajo: abajo)
            mandar(ventana, vista, .leftMouseDown, a)
            pasar(0.03)
            for i in 1...10 {
                let t = CGFloat(i) / 10
                mandar(ventana, vista, .leftMouseDragged, CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                pasar(0.015)
            }
            mandar(ventana, vista, .leftMouseUp, b)
            pasar(0.08)
        }
        func anotadas() -> String { modelo.mesa.partida.anotadas.joined(separator: " ") }
        func pieza(_ nombre: String) -> Pieza? { modelo.mesa.partida.actual[Casilla(nombre)!] }

        print("\nTocar y arrastrar")
        clic("e7")
        anotar(modelo.mesa.seleccion == nil, "un clic en una pieza del rival no elige nada")
        clic("e2")
        anotar(modelo.mesa.seleccion == Casilla("e2"), "un clic en el peón de e2 lo elige")
        anotar(Set(modelo.mesa.destinos) == [Casilla("e3")!, Casilla("e4")!], "se ofrecen e3 y e4")
        clic("e4")
        anotar(pieza("e4") == Pieza(bando: .blancas, tipo: .peon) && pieza("e2") == nil, "un clic en e4 lo mueve", anotadas())
        anotar(hasta(8) { modelo.mesa.partida.jugadas.count == 2 && !modelo.pensando }, "el rival contesta", anotadas())
        anotar(modelo.mesa.turnoHumano, "vuelve a tocarle a la persona")

        arrastrar("g1", "f3")
        anotar(pieza("f3") == Pieza(bando: .blancas, tipo: .caballo), "arrastrar el caballo de g1 a f3 lo mueve", anotadas())
        anotar(hasta(8) { modelo.mesa.partida.jugadas.count == 4 && !modelo.pensando }, "el rival contesta otra vez", anotadas())

        let antes = modelo.mesa.partida.jugadas.count
        arrastrar("a1", "a5")
        anotar(modelo.mesa.partida.jugadas.count == antes, "arrastrar la torre a una casilla que no vale no mueve nada")
        anotar(pieza("a1") == Pieza(bando: .blancas, tipo: .torre), "la torre sigue en a1")
        clic("h5")
        anotar(modelo.mesa.seleccion == nil, "un clic en una casilla vacía suelta la elección")

        print("\nDeshacer, cambiar de lado y partida nueva")
        modelo.deshacer()
        pasar(0.2)
        anotar(modelo.mesa.partida.jugadas.count == 2 && modelo.mesa.turnoHumano, "deshacer quita la jugada propia y la respuesta", anotadas())
        modelo.elegirBando(.negras)
        anotar(hasta(8) { modelo.mesa.partida.jugadas.count == 3 && !modelo.pensando }, "al pasar a negras, el rival juega con blancas", anotadas())
        // Con negras el tablero está dado vuelta: se busca una jugada legal cualquiera y se hace con clics.
        if let j = modelo.mesa.partida.jugables.first(where: { $0.corona == nil }) {
            clic(j.desde.nombre, abajo: .negras)
            clic(j.hasta.nombre, abajo: .negras)
            anotar(modelo.mesa.partida.jugadas.count >= 4, "con el tablero dado vuelta, los clics caen en la casilla correcta", anotadas())
            anotar(hasta(8) { modelo.mesa.partida.jugadas.count == 5 && !modelo.pensando }, "el rival contesta", anotadas())
        } else {
            anotar(false, "no encontré jugada para las negras")
        }
        modelo.pedirNueva()
        anotar(modelo.confirmando, "con una partida en curso, la nueva pide confirmación")
        modelo.nueva()
        anotar(hasta(8) { modelo.mesa.partida.jugadas.count == 1 && !modelo.pensando }, "la partida nueva con negras parte con la jugada del rival", anotadas())
        ventana.orderOut(nil)

        // MARK: Mientras el rival piensa

        // El nivel 8 es el que más tarda en contestar: da tiempo de arrepentirse a mitad de su jugada.
        print("\nMientras el rival piensa")
        let apuro = ModeloApp(nivel: 8, rival: rival)
        apuro.esperaMinima = 0.05
        func mover(_ desde: String, _ hasta: String) {
            apuro.apretar(Casilla(desde)!)
            apuro.apretar(Casilla(hasta)!)
        }
        func cuenta() -> Int { apuro.mesa.partida.jugadas.count }
        func hechas() -> String { apuro.mesa.partida.anotadas.joined(separator: " ") }

        mover("e2", "e4")
        anotar(apuro.pensando && cuenta() == 1, "con el nivel 8, el rival se queda pensando")
        apuro.deshacer()
        anotar(!apuro.pensando && cuenta() == 0 && apuro.mesa.turnoHumano, "deshacer mientras piensa devuelve la jugada y lo corta")
        pasar(1.6)
        anotar(cuenta() == 0 && apuro.aviso == nil, "la respuesta que venía en camino se descarta", hechas())

        mover("e2", "e4")
        apuro.elegirBando(.negras)
        anotar(!apuro.pensando && cuenta() == 1 && apuro.mesa.turnoHumano, "cambiar de lado mientras piensa deja la jugada pendiente a la persona")
        pasar(1.6)
        anotar(cuenta() == 1 && apuro.aviso == nil, "y el rival no juega por ella", hechas())
        apuro.elegirBando(.blancas)
        anotar(hasta(8) { cuenta() == 2 && !apuro.pensando }, "al volver a blancas, el rival contesta", hechas())

        mover("d2", "d4")
        apuro.nueva()
        anotar(!apuro.pensando && cuenta() == 0 && apuro.mesa.turnoHumano, "una partida nueva mientras piensa empieza limpia")
        pasar(1.6)
        anotar(cuenta() == 0 && apuro.aviso == nil, "y no le cae una jugada de la partida anterior", hechas())

        mover("d2", "d4")
        apuro.elegirNivel(1)
        apuro.deshacer()
        mover("g1", "f3")
        anotar(hasta(8) { cuenta() == 2 && !apuro.pensando && apuro.aviso == nil }, "después de todo eso, el rival sigue contestando", hechas())

        // MARK: Coronar

        print("\nCoronar")
        let corona = ModeloApp(mesa: Mesa(partida: Partida(desde: Posicion(fen: "1n2k3/P4ppp/8/8/8/8/5PPP/4K3 w - - 0 1")!)), rival: rival)
        corona.esperaMinima = 0.05
        let (ventana2, vista2) = armar(corona)
        func clic2(_ nombre: String) {
            let c = Tablero.centro(Casilla(nombre)!, lado: lado, abajo: .blancas)
            let p = CGPoint(x: disposicion.tablero.minX + c.x, y: disposicion.tablero.minY + c.y)
            mandar(ventana2, vista2, .leftMouseDown, p)
            pasar(0.03)
            mandar(ventana2, vista2, .leftMouseUp, p)
            pasar(0.1)
        }
        clic2("a7")
        clic2("a8")
        anotar(corona.mesa.coronacion != nil && corona.mesa.partida.jugadas.isEmpty, "llevar el peón a a8 pide elegir la pieza")
        clic2("e4")
        anotar(corona.mesa.coronacion == nil && corona.mesa.partida.jugadas.isEmpty, "un clic fuera cancela y el peón vuelve")
        clic2("a8")
        anotar(corona.mesa.coronacion != nil, "se puede volver a intentar")
        // La segunda pieza de la tira es la torre: queda una casilla bajo a8.
        clic2("a7")
        anotar(corona.mesa.partida.anotadas.first == "a8=T", "un clic en la torre corona torre", corona.mesa.partida.anotadas.joined(separator: " "))
        anotar(hasta(8) { corona.mesa.partida.jugadas.count == 2 && !corona.pensando }, "el rival contesta")
        ventana2.orderOut(nil)

        // MARK: El castillo, los puntos y la tienda

        // Lo que se guarda en este ensayo va a una caja aparte, que se borra al terminar: lo guardado de verdad no se toca.
        print("\nEl castillo, los puntos y la tienda")
        let dominio = Marca.bundleID + ".ensayo"
        UserDefaults.standard.removePersistentDomain(forName: dominio)
        guard let caja = UserDefaults(suiteName: dominio) else {
            print("  FALLA no pude abrir una caja de preferencias para el ensayo")
            return false
        }
        defer {
            // Se borra lo guardado y también el archivo vacío que el sistema deja en su lugar.
            caja.removePersistentDomain(forName: dominio)
            CFPreferencesAppSynchronize(dominio as CFString)
            let archivo = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences/\(dominio).plist")
            try? FileManager.default.removeItem(at: archivo)
        }
        guard let gorra = Tienda.articulo("gorra"), let corona = Tienda.articulo("corona"), let olla = Tienda.articulo("olla") else {
            print("  FALLA faltan artículos en la tienda")
            return false
        }

        // El rey negro encerrado tras sus peones: Ta8 es mate.
        let mateEnUna = Posicion(fen: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")!
        let juego = ModeloApp(mesa: Mesa(partida: Partida(desde: mateEnUna)), nivel: 1, rival: rival, guardarEn: caja,
                              creado: false, lugar: .personaje)
        juego.esperaMinima = 0.05
        anotar(juego.lugar == .personaje && !juego.creado, "la primera vez se empieza creando el personaje")
        juego.retocar { $0.peinado = .rizado; $0.colorRopa = 0x2FAE68 }
        juego.nombrar("Un nombre larguísimo")
        anotar(juego.perfil.nombre.count == 14, "el nombre se corta a 14 letras", juego.perfil.nombre)
        juego.nombrar("Alex")
        juego.cerrarPersonaje()
        anotar(juego.lugar == .castillo && juego.creado, "al terminar de crearlo se pasa al castillo")
        anotar(juego.abierto(1) && !juego.abierto(2), "solo el primer rival está abierto")
        juego.jugar(contra: 2)
        anotar(juego.lugar == .castillo, "un rival cerrado no se puede enfrentar")

        juego.seguir()
        juego.apretar(Casilla("a1")!)
        juego.apretar(Casilla("a8")!)
        anotar(juego.cierre?.resultado == .victoria, "dar mate cierra la partida con victoria")
        anotar(juego.perfil.puntos == 230 && juego.cierre?.total == 230, "los puntos de la partida se suman al perfil", "\(juego.perfil.puntos)")
        anotar(juego.cierre?.premios == [olla] && juego.perfil.tiene(olla), "Pipo entrega su olla")
        anotar(juego.cierre?.estrellasNuevas == 1 && juego.perfil.totalDeEstrellas == 1 && juego.perfil.estrellas(deNivel: 1) == 1,
               "el jaque del mate deja la primera estrella", "\(juego.perfil.totalDeEstrellas)")
        anotar(juego.abierto(2) && juego.siguienteRival?.nivel == 2 && juego.cierre?.abierto == 2, "se abre el segundo rival")
        anotar(!juego.puedeDeshacer, "una partida terminada no se deshace")
        juego.deshacer()
        anotar(juego.perfil.puntos == 230 && juego.mesa.partida.final != nil, "y pedirlo igual no cambia nada")

        anotar(juego.comprar(gorra) && juego.perfil.puntos == 150 && juego.jugador.sombrero == .gorra, "comprar la gorra la descuenta y la deja puesta")
        anotar(!juego.comprar(corona) && juego.perfil.puntos == 150, "sin puntos no hay corona")
        juego.alternar(olla)
        anotar(juego.jugador.sombrero == .olla, "ponerse la olla reemplaza a la gorra")
        juego.alternar(olla)
        anotar(juego.jugador.sombrero == .ninguno && juego.perfil.tiene(gorra), "y se la puede quitar sin perder nada")
        anotar(juego.jugador.peinado == .rizado, "lo que se eligió al crear el personaje sigue ahí")

        let leido = Preferencias.cargar(de: caja)
        anotar(leido.creado && leido.perfil == juego.perfil && leido.personaje == juego.base && leido.cobrada && leido.nivel == 1,
               "el personaje, los puntos y lo comprado quedan guardados")
        let vuelto = ModeloApp(guardado: leido, rival: nil, guardarEn: nil)
        anotar(vuelto.lugar == .castillo && vuelto.elegido == 2 && vuelto.cierre == nil,
               "al volver a abrir se parte en el castillo, frente al rival que sigue")
        anotar(vuelto.perfil.puntos == 150, "y la partida terminada no se cobra otra vez")
        anotar(vuelto.perfil.totalDeEstrellas == 1 && !vuelto.sonido, "la estrella queda guardada, y los sonidos parten apagados")
        // El interruptor de los sonidos se recuerda. En el ensayo nada suena.
        Sonidos.pedidos = []
        juego.alternarSonido()
        anotar(juego.sonido && Preferencias.cargar(de: caja).sonido && Sonidos.pedidos == [.estrella],
               "encender los sonidos queda guardado y deja oír uno")
        juego.alternarSonido()
        anotar(!juego.sonido && !Preferencias.cargar(de: caja).sonido && Sonidos.pedidos == [.estrella], "y apagarlos, también")

        // Con los sonidos encendidos, cada jugada pide uno solo: el de lo más importante que pasó.
        let reyYTorre = Posicion(fen: "4k3/8/8/8/8/8/8/R3K3 w - - 0 1")!
        func suena(_ desde: String, _ hasta: String, en posicion: Posicion, nivel: Int, perfil: Perfil = Perfil(nombre: ""),
                   lugar: Lugar = .partida) -> [Sonido] {
            let sonoro = ModeloApp(mesa: Mesa(partida: Partida(desde: posicion)), nivel: nivel, rival: nil, perfil: perfil,
                                   lugar: lugar, sonido: true)
            Sonidos.pedidos = []
            sonoro.apretar(Casilla(desde)!)
            sonoro.apretar(Casilla(hasta)!)
            return Sonidos.pedidos
        }
        anotar(suena("a1", "a2", en: reyYTorre, nivel: 3) == [.mover], "una jugada tranquila suena a madera")
        anotar(suena("a1", "a8", en: reyYTorre, nivel: 3) == [.jaque], "un jaque suena a jaque")
        anotar(suena("a1", "a8", en: reyYTorre, nivel: 1) == [.estrella], "si con eso se logra un reto, suena la estrella y nada más")
        anotar(suena("a1", "a8", en: mateEnUna, nivel: 1) == [.victoria], "y el mate suena a victoria, una sola vez")
        var conEstrella = Perfil(nombre: "")
        if let reto = Retos.reto("1-jaque") { conEstrella.ganarEstrella(reto) }
        anotar(suena("a1", "a8", en: reyYTorre, nivel: 1, perfil: conEstrella) == [.jaque], "una estrella que ya se tenía no vuelve a sonar")
        anotar(suena("a1", "a8", en: reyYTorre, nivel: 3, lugar: .castillo).isEmpty, "y fuera de la partida no suena ninguna jugada")

        // Dejar una partida a medias no pierde la estrella ya lograda.
        let dejando = ModeloApp(nivel: 1, rival: nil, lugar: .partida)
        dejando.apretar(Casilla("e2")!)
        dejando.apretar(Casilla("e4")!)
        anotar(dejando.retos.first?.estado == .logrado && dejando.perfil.totalDeEstrellas == 0, "abrir con el peón de rey logra el primer reto de Pipo")
        dejando.nueva()
        anotar(dejando.perfil.totalDeEstrellas == 1 && dejando.perfil.puntos == Retos.puntosPorEstrella && dejando.mesa.partida.jugadas.isEmpty,
               "empezar de nuevo guarda esa estrella, con sus puntos", "\(dejando.perfil.puntos)")
        dejando.apretar(Casilla("e2")!)
        dejando.apretar(Casilla("e4")!)
        dejando.nueva()
        anotar(dejando.perfil.totalDeEstrellas == 1 && dejando.perfil.puntos == Retos.puntosPorEstrella, "y no la cobra dos veces")

        // El reto del día del ensayo: capturar una pieza sin defensa. El caballo se lleva el peón de e5.
        let peonSolo = Posicion(fen: "rnbqkbnr/pppp1ppp/8/4p3/8/5N2/PPPPPPPP/RNBQKB1R w KQkq - 0 2")!
        anotar(RetoDelDia.de(dia: Dia.numero(de: ModeloApp.reloj())).id == "dia-sola", "el día del ensayo toca capturar una pieza sin defensa")
        anotar(suena("f3", "e5", en: peonSolo, nivel: 1) == [.estrella], "cumplir el reto del día suena como una estrella nueva")
        var yaCumplido = Perfil(nombre: "")
        yaCumplido.cumplirElDia(Dia.numero(de: ModeloApp.reloj()))
        anotar(suena("f3", "e5", en: peonSolo, nivel: 1, perfil: yaCumplido) == [.captura], "pero si ya se cumplió hoy, suena la captura y nada más")
        let diario = ModeloApp(mesa: Mesa(partida: Partida(desde: peonSolo)), nivel: 1, rival: nil, lugar: .partida)
        diario.apretar(Casilla("f3")!)
        diario.apretar(Casilla("e5")!)
        anotar(diario.retoDelDiaEnJuego.estado == .logrado && !diario.perfil.cumplioElDia(diario.hoy), "el panel lo marca logrado mientras se juega")
        diario.nueva()
        anotar(diario.perfil.cumplioElDia(diario.hoy) && diario.racha == 1 && diario.perfil.puntos == RetoDelDia.puntos,
               "dejar la partida guarda el reto del día, con su racha y sus 50 puntos", "\(diario.perfil.puntos)")
        anotar(diario.retoDelDiaEnJuego.teniaEstrella, "y en la partida que sigue ya aparece cumplido")
        // El reloj de torneo, con un cronómetro de mentira para no esperar.
        var cuando = 100.0
        let cronometroDeVerdad = ModeloApp.cronometro
        ModeloApp.cronometro = { cuando }
        let dominioReloj = "local.siege.ensayo.reloj"
        UserDefaults.standard.removePersistentDomain(forName: dominioReloj)
        let cajaReloj = UserDefaults(suiteName: dominioReloj)
        let contra = ModeloApp(nivel: 1, rival: nil, guardarEn: cajaReloj, lugar: .castillo)
        contra.elegirRitmo(.relampago)
        contra.jugar(contra: 1)
        anotar(contra.ritmo == .relampago && contra.segundos == [.blancas: 182, .negras: 182], "jugar con relámpago pone 3:02 en los dos relojes")
        cuando += 10; contra.tic()
        anotar(contra.segundos[.blancas] == 182, "con la bienvenida a la vista el reloj no corre")
        contra.empezarReloj()
        cuando += 10; contra.tic()
        anotar(contra.segundos == [.blancas: 172, .negras: 182], "después corre el de quien le toca")
        cuando += 2
        contra.apretar(Casilla("e2")!)
        contra.apretar(Casilla("e4")!)
        anotar(contra.segundos[.blancas] == 172, "al jugar se le suman sus 2 segundos")
        anotar(!contra.puedeDeshacer, "con reloj no se deshace")
        cuando += 5; contra.tic()
        anotar(contra.segundos == [.blancas: 172, .negras: 177], "y ahora corre el del rival")
        contra.irAlCastillo()
        cuando += 60; contra.tic()
        contra.elegirRitmo(.clasico)
        contra.seguir()
        contra.tic()
        anotar(contra.segundos[.negras] == 177 && contra.ritmo == .relampago, "en el castillo queda en pausa, y elegir otro reloj no toca la partida")
        contra.guardarReloj()
        if let cajaReloj {
            let vuelta = ModeloApp(guardado: Preferencias.cargar(de: cajaReloj), rival: nil, guardarEn: nil)
            anotar(vuelta.ritmoElegido == .clasico, "el reloj elegido se recuerda")
            let g = Preferencias.cargar(de: cajaReloj)
            anotar(g.reloj == contra.reloj && g.reloj != nil, "y el tiempo de la partida a medias, también")
        }
        contra.nueva()
        anotar(contra.ritmo == .relampago && contra.segundos[.blancas] == 182, "empezar de nuevo mantiene el reloj de la partida, lleno")
        contra.apretar(Casilla("e2")!)
        cuando += 500; contra.tic()
        anotar(contra.mesa.partida.final == .tiempo(ganador: .negras) && contra.cierre?.resultado == .derrota && contra.mesa.seleccion == nil,
               "si se acaba el tiempo la partida termina, se cobra y se suelta la pieza")
        contra.elegirRitmo(nil)
        contra.jugar(contra: 1)
        cuando += 500; contra.tic()
        anotar(contra.ritmo == nil && contra.segundos.isEmpty && contra.mesa.partida.enCurso, "sin reloj, todo como siempre")
        ModeloApp.cronometro = cronometroDeVerdad
        UserDefaults.standard.removePersistentDomain(forName: dominioReloj)

        Sonidos.pedidos = []
        anotar(!juego.sonido && juego.comprar(gorra) == false && Sonidos.pedidos.isEmpty, "con los sonidos apagados no se pide ninguno")

        juego.irAlCastillo()
        anotar(juego.lugar == .castillo && juego.elegido == 2, "del resumen se vuelve al castillo con el rival nuevo elegido")
        juego.bandoElegido = .negras
        juego.jugar(contra: 2)
        anotar(juego.lugar == .partida && juego.nivel == 2 && juego.cierre == nil && !juego.cobrada && juego.mesa.humano == .negras,
               "jugar contra el segundo empieza una partida nueva, con negras")
        anotar(hasta(8) { juego.mesa.partida.jugadas.count == 1 && !juego.pensando }, "y abre el rival, con blancas")
        if let j = juego.mesa.partida.jugables.first(where: { $0.corona == nil }) {
            juego.apretar(j.desde)
            juego.apretar(j.hasta)
            anotar(hasta(8) { juego.mesa.partida.jugadas.count == 3 && !juego.pensando }, "la partida sigue su curso")
        }
        juego.irAlCastillo()
        anotar(juego.lugar == .castillo && juego.partidaAMedias && juego.elegido == 2, "ir al castillo deja la partida a medias y a su rival elegido")
        let dejada = Preferencias.cargar(de: caja)
        let retomado = ModeloApp(guardado: dejada, rival: nil, guardarEn: nil)
        anotar(retomado.lugar == .partida && retomado.nivel == 2 && retomado.mesa.partida.jugadas.count == 3 && retomado.mesa.humano == .negras,
               "si se cierra la app con una partida a medias, se vuelve a ella")
        juego.seguir()
        anotar(juego.lugar == .partida && juego.mesa.partida.jugadas.count == 3, "y desde el castillo se puede seguir")
        juego.deshacer()
        anotar(juego.deshizo && juego.mesa.partida.jugadas.count == 1, "deshacer queda anotado: esa partida ya no da el premio por no deshacer")
        juego.pedirNueva()
        anotar(juego.confirmando, "empezar de nuevo con la partida a medias pide confirmación")
        juego.confirmando = false
        anotar(!juego.abierto(5), "el quinto rival sigue cerrado")
        // Antes había un atajo en el menú que abría a todos. Ya no existe, y lo que haya quedado guardado de él no abre nada.
        caja.set(true, forKey: "todosAbiertos")
        let sinAtajo = ModeloApp(guardado: Preferencias.cargar(de: caja), rival: nil, guardarEn: nil)
        anotar(!sinAtajo.abierto(5) && !sinAtajo.abierto(8) && sinAtajo.abierto(sinAtajo.perfil.nivelAbierto),
               "no hay atajo: los rivales se abren solo venciendo al anterior")
        caja.removeObject(forKey: "todosAbiertos")

        // MARK: Los botones, con clics

        // Cada botón importante anota dónde quedó en la ventana, y aquí se le hace clic en el centro,
        // igual que al tablero: así se comprueba que el clic llega y que nada lo tapa.
        print("\nLos botones, con clics")
        var conPuntos = Perfil(nombre: "")
        conPuntos.sumar(100)
        let pantallas = ModeloApp(nivel: 1, rival: rival, perfil: conPuntos, lugar: .castillo)
        pantallas.esperaMinima = 0.05
        EnsayoGestos.marcos = [:]
        EnsayoGestos.observado = pantallas
        let (ventana3, vista3) = armar(pantallas)
        func hay(_ nombre: String) -> Bool {
            pasar(0.05)
            return EnsayoGestos.marcos[nombre] != nil
        }
        func clicEn(_ nombre: String, en ventana: NSWindow, _ vista: NSView) -> Bool {
            pasar(0.05)
            guard let marco = EnsayoGestos.marcos[nombre] else { return false }
            let p = CGPoint(x: marco.midX, y: marco.midY)
            mandar(ventana, vista, .leftMouseDown, p)
            pasar(0.04)
            mandar(ventana, vista, .leftMouseUp, p)
            pasar(0.45)
            return true
        }
        func toco(_ nombre: String) -> Bool { clicEn(nombre, en: ventana3, vista3) }

        anotar(hay("Jugar contra Pipo") && hay("Mi personaje"), "la ventana sabe dónde quedaron sus botones", "\(EnsayoGestos.marcos.count)")
        anotar(toco("Trasto, el bufón") && pantallas.elegido == 2, "un clic en la tarjeta de Trasto lo elige")
        anotar(!hay("Jugar contra Trasto"), "y como está cerrado, no hay botón para jugar")
        anotar(toco("Pipo, el paje") && pantallas.elegido == 1, "un clic en la tarjeta de Pipo lo elige")
        anotar(hay("Torre 1") && hay("Torre 8") && hay("Castillo: estrellas"), "el castillo muestra la muralla, con sus ocho torres, y la cuenta de estrellas")
        anotar(hay("Castillo: reto del día") && hay("Castillo: medallas"), "el castillo muestra el reto del día y el botón de las medallas")
        anotar(toco("Castillo: medallas") && pantallas.lugar == .medallas && hay("Medalla primera") && hay("Medalla estrellas"),
               "un clic en Medallas abre el álbum con las quince")
        anotar(toco("Medallas: castillo") && pantallas.lugar == .castillo, "y el botón Castillo vuelve")
        MenuReloj.menu(pantallas).performActionForItem(at: 2)
        anotar(pantallas.ritmoElegido == .rapido && MenuReloj.menu(pantallas).items[2].state == .on, "el menú del reloj elige el rápido y lo marca")
        MenuReloj.menu(pantallas).performActionForItem(at: 0)
        anotar(pantallas.ritmoElegido == nil, "y Sin reloj lo quita")
        anotar(toco("Torre 2") && pantallas.elegido == 2, "un clic en la torre de Trasto lo elige")
        anotar(toco("Torre 1") && pantallas.elegido == 1, "y uno en la de Pipo vuelve a él")
        anotar(hay("Reto 1-centro") && hay("Reto 1-sacar") && hay("Reto 1-jaque"),
               "se ven los tres retos de Pipo")
        anotar(hay("Elegir el reloj") && toco("Cambiar los colores") && pantallas.bandoElegido == .negras, "un clic en el botón del reloj cambia los colores")
        anotar(toco("Cambiar los colores") && pantallas.bandoElegido == .blancas, "y otro los devuelve")
        // El menú detiene todo mientras está abierto: un temporizador lo cierra apenas se abre.
        var abiertos = 0
        let oido = NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: nil) { nota in
            guard let menu = nota.object as? NSMenu, menu.items.count == 4 else { return }
            abiertos += 1
            RunLoop.main.add(Timer(timeInterval: 0.1, repeats: false) { _ in menu.cancelTracking() }, forMode: .common)
        }
        anotar(toco("Elegir el reloj") && abiertos == 1, "un clic en el renglón del reloj abre el menú con las cuatro opciones", "\(abiertos)")
        NotificationCenter.default.removeObserver(oido)
        anotar(toco("Mi personaje") && pantallas.lugar == .personaje, "un clic en Mi personaje abre el vestidor")
        anotar(toco("Gorra") && hay("Comprar"), "un clic en la gorra la muestra para probar, con su botón de comprar")
        anotar(toco("Comprar") && pantallas.perfil.puntos == 20 && pantallas.jugador.sombrero == .gorra, "un clic en Comprar la compra y la pone")
        anotar(hay("Espejo: sombrero gorra") && !hay("Dejar de probar"), "puesta, se ve en el espejo y el único botón es Quitármelo")
        anotar(toco("Quitármelo") && pantallas.jugador.sombrero == .ninguno, "un clic en Quitármelo la saca")
        anotar(hay("Espejo: sombrero ninguno") && !hay("Quitármelo"), "y el espejo la muestra sin la gorra, no como si siguiera puesta")
        anotar(toco("Gorra") && hay("Espejo: sombrero gorra") && hay("Ponérmelo"), "otro clic en la gorra la vuelve a probar")
        anotar(toco("Gorra") && hay("Espejo: sombrero ninguno") && !hay("Ponérmelo"), "y un clic más en la misma la suelta")
        anotar(toco("Gorra") && toco("Ponérmelo") && pantallas.jugador.sombrero == .gorra && hay("Quitármelo"), "Ponérmelo la pone")
        anotar(toco("Quitármelo") && pantallas.jugador.sombrero == .ninguno && hay("Espejo: sombrero ninguno"), "y Quitármelo la saca otra vez")
        anotar(toco("Lentes") && hay("Lentes redondos") && !hay("Gorra"), "un clic en Lentes cambia de sección")
        anotar(toco("Listo") && pantallas.lugar == .castillo, "un clic en Listo vuelve al castillo")
        anotar(toco("Jugar contra Pipo") && pantallas.lugar == .partida && pantallas.nivel == 1, "un clic en Jugar empieza la partida")
        anotar(hay("Reto 1-centro") && pantallas.retos.count == 3 && pantallas.retos.allSatisfy { $0.estado == .pendiente },
               "en la partida están los tres retos, todavía sin lograr")
        anotar(toco("Reto 1-centro") && pantallas.pista?.reto == "1-centro" && pantallas.dichoJugador == Retos.reto("1-centro")?.pista,
               "un clic en un reto hace que el personaje diga su pista", pantallas.dichoJugador)
        anotar(toco("Reto 1-centro") && pantallas.pista == nil, "y otro clic la quita")
        anotar(!pantallas.sonido, "los sonidos parten apagados")
        anotar(toco("Castillo") && pantallas.lugar == .castillo, "y el botón Castillo vuelve desde la partida")
        ventana3.orderOut(nil)

        // La primera pantalla: sin tienda, con las opciones del personaje en grande.
        let nuevo = ModeloApp(nivel: 1, creado: false, lugar: .personaje)
        EnsayoGestos.marcos = [:]
        EnsayoGestos.observado = nuevo
        let (ventanaNueva, vistaNueva) = armar(nuevo)
        func tocoNueva(_ nombre: String) -> Bool { clicEn(nombre, en: ventanaNueva, vistaNueva) }
        anotar(hay("Al castillo") && hay("Peinado rizado") && hay("Cara cuadrado") && !hay("Sombreros") && !hay("Gorra"),
               "al crear el personaje no hay tienda: solo cómo es")
        anotar(tocoNueva("Peinado rizado") && nuevo.base.peinado == .rizado, "un clic en un peinado lo elige")
        anotar(tocoNueva("Peinado calvo") && nuevo.base.peinado == .calvo, "también en uno de la segunda fila")
        anotar(tocoNueva("Cara cuadrado") && nuevo.base.rostro == .cuadrado, "un clic en una cara la elige")
        anotar(tocoNueva("Pestañas") && nuevo.base.pestanas, "y un clic en Pestañas las pone")
        anotar(tocoNueva("Al castillo") && nuevo.lugar == .castillo && nuevo.creado, "Al castillo termina de crearlo")
        anotar(tocoNueva("Mi personaje") && hay("Sombreros") && hay("Gorra"), "y después, en Mi personaje, la tienda sí está")
        ventanaNueva.orderOut(nil)

        // El resumen del final: se da mate con dos clics y se usan sus botones.
        let ultima = ModeloApp(mesa: Mesa(partida: Partida(desde: mateEnUna)), nivel: 1, rival: rival, lugar: .partida)
        ultima.esperaMinima = 0.05
        EnsayoGestos.marcos = [:]
        EnsayoGestos.observado = ultima
        let (ventana4, vista4) = armar(ultima)
        for nombre in ["a1", "a8"] {
            let p = punto(nombre, abajo: .blancas)
            mandar(ventana4, vista4, .leftMouseDown, p)
            pasar(0.03)
            mandar(ventana4, vista4, .leftMouseUp, p)
            pasar(0.06)
        }
        anotar(ultima.chispa.map { $0.puntos > 0 && $0.casilla == Casilla("a8") } ?? false, "la jugada que da puntos los muestra subiendo desde su casilla",
               ultima.chispa.map { "+\($0.puntos)" } ?? "sin chispa")
        anotar(hasta(3) { ultima.cierre != nil } && hay("Cierre: siguiente"), "dar mate con clics muestra el resumen sobre el tablero")
        anotar(hay("Cierre: estrellas") && ultima.cierre?.retos.count == 3 && (Retos.reto("1-jaque").map { ultima.perfil.tieneEstrella($0) } ?? false),
               "el resumen trae las tres estrellas de Pipo y guarda la del jaque", "\(ultima.cierre?.estrellasNuevas ?? 0) nuevas")
        anotar(hasta(3) { ultima.chispa == nil }, "y la celebración de la jugada se retira sola")
        anotar(clicEn("Cierre: La olla de Pipo", en: ventana4, vista4) && ultima.jugador.sombrero == .olla, "un clic en Ponérmelo pone el premio")
        anotar(clicEn("Cierre: siguiente", en: ventana4, vista4) && ultima.nivel == 2 && ultima.cierre == nil && ultima.lugar == .partida,
               "un clic en Contra Trasto empieza la partida que sigue")
        ventana4.orderOut(nil)

        // MARK: El repaso

        // El mate del pastor a una jugada del final. Con el mate, el motor mira la partida entera
        // y el resumen ofrece repasarla.
        print("\nEl repaso")
        var pastor = Partida()
        for texto in ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6"] {
            if let j = Jugada(uci: texto) { pastor.jugar(j) }
        }
        let repasado = ModeloApp(mesa: Mesa(partida: pastor), nivel: 1, rival: rival, lugar: .partida)
        repasado.esperaMinima = 0.05
        EnsayoGestos.marcos = [:]
        EnsayoGestos.observado = repasado
        let (ventana5, vista5) = armar(repasado)
        func toco5(_ nombre: String) -> Bool { clicEn(nombre, en: ventana5, vista5) }
        /// Una tecla apretada sobre la ventana, dada por su código: 123 y 124 son las flechas y 53 es Esc.
        func evento(_ codigo: UInt16) -> NSEvent? {
            NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                             windowNumber: ventana5.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
                             isARepeat: false, keyCode: codigo)
        }
        func tecla(_ codigo: UInt16) {
            if let e = evento(codigo) { ventana5.sendEvent(e) }
            pasar(0.3)
        }
        for nombre in ["h5", "f7"] {
            let p = punto(nombre, abajo: .blancas)
            mandar(ventana5, vista5, .leftMouseDown, p)
            pasar(0.03)
            mandar(ventana5, vista5, .leftMouseUp, p)
            pasar(0.06)
        }
        anotar(hasta(3) { repasado.cierre != nil }, "el mate del pastor termina la partida", repasado.mesa.partida.anotadas.joined(separator: " "))
        anotar(hasta(30) { repasado.repaso != nil } && repasado.avanceRepaso == nil, "mientras se lee el resumen, el motor repasa la partida")
        if let r = repasado.repaso, r.jugadas.count == 7 {
            let n = r.jugadas.count
            anotar(r.ventaja.count == n + 1 && r.ventaja[n] == 1, "el repaso trae las siete jugadas y termina ganado")
            anotar(r.jugadas[6].frase == "¡Jaque mate!" && r.jugadas[6].calidad <= .mejor, "la última queda como el jaque mate",
                   r.jugadas[6].calidad.nombre)
            anotar(r.jugadas[5].calidad == .grave && r.jugadas[5].frase.hasPrefix("Con esto puedes dar jaque mate."),
                   "y el descuido de Pipo, como un error grave", r.jugadas[5].frase)
            anotar(toco5("Cierre: Repasar") && repasado.enRepaso && repasado.repasando == (r.momentos.first ?? 0),
                   "un clic en Repasar la partida abre el repaso en su primer momento", "jugada \((repasado.repasando ?? -1) + 1)")
            anotar(hay("Repaso: gráfica") && !hay("Cierre: Repasar"), "el resumen deja su lugar al tablero del repaso")

            // El tablero del repaso: las piezas viajan de una posición a otra y lo que explica la jugada sale por pasos.
            /// Cómo queda el tablero cuando terminó de mostrar una jugada: su posición, su insignia y todos sus globos.
            func completo(_ k: Int) -> TableroRepaso.Estado {
                TableroRepaso.Estado(puesta: k + 1, marcada: k, revelado: r.jugadas[k].notas.count + 1)
            }
            func llega(_ k: Int) -> Bool { hasta(5) { EnsayoGestos.tablero == completo(k) } }
            /// Las posiciones por las que pasó el tablero, sin repetir las seguidas.
            func recorrido() -> [Int] {
                EnsayoGestos.historia.map(\.puesta).reduce(into: [Int]()) { lista, p in if lista.last != p { lista.append(p) } }
            }
            /// En ningún momento hubo algo fuera de lugar: mientras las piezas viajan no hay insignia ni globos,
            /// y una jugada marcada siempre tiene sus piezas ya puestas.
            func enOrden() -> Bool {
                EnsayoGestos.historia.allSatisfy { e in e.marcada.map { e.puesta == $0 + 1 } ?? (e.revelado == 0) }
            }
            let mate = repasado.repasando ?? 0
            anotar(llega(mate), "el tablero muestra la jugada con su insignia y sus globos",
                   r.jugadas[mate].notas.map(\.texto).joined(separator: " · "))
            let pasos = EnsayoGestos.historia.filter { $0.marcada == mate }.map(\.revelado)
            anotar(pasos.count >= 2 && pasos == Array((pasos.first ?? 0)...(r.jugadas[mate].notas.count + 1)) && enOrden(),
                   "primero la insignia y después los globos, de a uno", pasos.map(String.init).joined(separator: " → "))

            /// Un clic en el centro de la columna de una jugada, en la gráfica.
            func columna(_ k: Int) -> Bool {
                pasar(0.05)
                guard let marco = EnsayoGestos.marcos["Repaso: gráfica"] else { return false }
                let x = (Columnas.borde(k, de: n, ancho: marco.width) + Columnas.borde(k + 1, de: n, ancho: marco.width)) / 2
                let p = CGPoint(x: marco.minX + x, y: marco.midY)
                mandar(ventana5, vista5, .leftMouseDown, p)
                pasar(0.04)
                mandar(ventana5, vista5, .leftMouseUp, p)
                pasar(0.3)
                return true
            }
            EnsayoGestos.historia = []
            anotar(columna(0) && repasado.repasando == 0, "un clic en la primera columna de la gráfica va a la primera jugada")
            // De lejos, las piezas primero se acomodan como estaban antes de la jugada y después la jugada se hace.
            anotar(llega(0) && recorrido() == [n, 0, 1] && enOrden(), "las piezas vuelven al principio y de ahí se hace la jugada",
                   recorrido().map(String.init).joined(separator: " → "))
            anotar(columna(n - 1) && repasado.repasando == n - 1, "y uno en la última, al mate")
            anotar(columna(3) && repasado.repasando == 3 && llega(3), "y uno en el medio, a esa jugada")
            EnsayoGestos.historia = []
            let paso = Date()
            anotar(toco5("Repaso: siguiente") && repasado.repasando == 4, "el botón de la derecha pasa a la jugada siguiente")
            anotar(llega(4) && recorrido() == [4, 5] && enOrden(), "la pieza va directo a su casilla, sin pasar por otra posición",
                   "\(String(format: "%.1f", Date().timeIntervalSince(paso))) s; \(EnsayoGestos.historia.map { "\($0.puesta)/\($0.marcada.map(String.init) ?? "-")/\($0.revelado)" }.joined(separator: " "))")
            EnsayoGestos.historia = []
            anotar(toco5("Repaso: anterior") && repasado.repasando == 3, "y el de la izquierda vuelve")
            anotar(llega(3) && recorrido() == [5, 4] && enOrden(), "la pieza vuelve a donde estaba",
                   EnsayoGestos.historia.map { "\($0.puesta)/\($0.marcada.map(String.init) ?? "-")/\($0.revelado)" }.joined(separator: " "))
            tecla(124)
            anotar(repasado.repasando == 4, "la flecha derecha del teclado hace lo mismo")
            tecla(123)
            tecla(123)
            anotar(repasado.repasando == 2, "y la flecha izquierda, también")
            anotar(toco5("Repaso: momento") && r.momentos.contains(repasado.repasando ?? -1) && hasta(2) { hay("Repaso: cuál momento") },
                   "el botón de momentos clave salta a uno de ellos, y el panel dice cuál es", "jugada \((repasado.repasando ?? -1) + 1)")
            // El porqué de un letrero: se abre al tocarlo y se cierra con Esc, tocándolo otra vez o pasando de jugada.
            let conLetrero = repasado.repasando ?? 0
            if llega(conLetrero), let letrero = r.jugadas[conLetrero].notas.first {
                let nombre = "Letrero: \(letrero.texto)"
                anotar(toco5(nombre) && repasado.explicada == 0 && hasta(2) { hay("Porqué") }, "tocar un letrero del tablero abre su porqué", letrero.porque)
                tecla(53)
                anotar(repasado.explicada == nil && repasado.enRepaso, "Esc cierra el porqué y el repaso sigue abierto")
                anotar(toco5(nombre) && repasado.explicada == 0 && toco5(nombre) && repasado.explicada == nil, "tocar el letrero otra vez también lo cierra")
                _ = toco5(nombre)
                tecla(repasado.repasando == 0 ? 124 : 123)
                anotar(repasado.explicada == nil, "y al pasar a otra jugada no queda abierto")
            } else {
                anotar(false, "el momento clave no trae letreros", "jugada \(conLetrero + 1)")
            }
            // Varias flechas seguidas, sin esperar a que el tablero termine: llega a la última y nada queda a medias.
            _ = columna(0)
            _ = llega(0)
            EnsayoGestos.historia = []
            for _ in 0..<4 {
                if let e = evento(124) { ventana5.sendEvent(e) }
                pasar(0.06)
            }
            anotar(repasado.repasando == 4 && llega(4) && enOrden(), "cuatro flechas seguidas llevan a la cuarta jugada, sin globos de las del camino",
                   recorrido().map(String.init).joined(separator: " → "))
            // Con SIEGE_CUADROS=<carpeta>, la ventana se dibuja a sí misma mientras el tablero hace una jugada y deja
            // los cuadros ahí, para mirar el movimiento. No es una captura de pantalla: la ventana sigue invisible.
            if let carpeta = ProcessInfo.processInfo.environment["SIEGE_CUADROS"] {
                try? FileManager.default.createDirectory(atPath: carpeta, withIntermediateDirectories: true)
                func cuadros(_ nombre: String, _ cuantos: Int) {
                    for k in 0..<cuantos {
                        if let imagen = vista5.bitmapImageRepForCachingDisplay(in: vista5.bounds) {
                            vista5.cacheDisplay(in: vista5.bounds, to: imagen)
                            let archivo = URL(fileURLWithPath: carpeta).appendingPathComponent(String(format: "%@-%02d.png", nombre, k))
                            try? imagen.representation(using: .png, properties: [:])?.write(to: archivo)
                        }
                        pasar(0.03)
                    }
                }
                if let e = evento(124) { ventana5.sendEvent(e) }
                cuadros("paso", 56)
                if let e = evento(124) { ventana5.sendEvent(e) }
                cuadros("captura", 50)
                _ = columna(0)
                cuadros("salto", 26)
            }
            tecla(53)
            anotar(!repasado.enRepaso && hay("Cierre: Repasar"), "Esc cierra el repaso y vuelve el resumen")
            anotar(evento(124).map { !VentanaJuego.teclaDelRepaso($0, en: repasado) } ?? false, "fuera del repaso, las flechas no se tocan")
            anotar(toco5("Cierre: Repasar") && toco5("Repaso: cerrar") && !repasado.enRepaso, "la equis también lo cierra")
            anotar(toco5("Cierre: Repasar") && toco5("Repaso: contra") && repasado.nivel == 2 && repasado.lugar == .partida
                   && repasado.repaso == nil && repasado.repasando == nil && repasado.cierre == nil,
                   "desde el repaso se pasa al rival que sigue, y el repaso viejo se va")
        } else {
            anotar(false, "el repaso del mate del pastor no llegó entero")
        }
        ventana5.orderOut(nil)
        EnsayoGestos.observado = nil

        // Empezar otra partida a mitad del repaso: el motor lo deja y contesta la jugada nueva sin hacer esperar.
        var larga = Partida()
        for texto in Muestras.partidaDeRepaso.split(separator: " ") {
            if let j = Jugada(uci: String(texto)) { larga.jugar(j) }
        }
        let apurado = ModeloApp(mesa: Mesa(partida: larga), nivel: 1, rival: rival, lugar: .partida)
        apurado.esperaMinima = 0.05
        apurado.mostrarCierre()
        anotar(apurado.cierre != nil && apurado.avanceRepaso != nil, "al terminar una partida de 40 jugadas, el motor empieza a repasarla")
        pasar(0.4)
        anotar(apurado.repaso == nil && (apurado.avanceRepaso ?? 0) > 0, "y va diciendo cuánto lleva",
               "\(Int(((apurado.avanceRepaso ?? 0) * 100).rounded())) %")
        let corte = Date()
        apurado.revancha()
        anotar(apurado.repaso == nil && apurado.avanceRepaso == nil && apurado.cierre == nil, "una revancha a mitad del repaso lo deja")
        apurado.apretar(Casilla("e2")!)
        apurado.apretar(Casilla("e4")!)
        anotar(hasta(2) { apurado.mesa.partida.jugadas.count == 2 && !apurado.pensando },
               "y el rival contesta sin esperar a que el repaso termine", String(format: "%.1f s", Date().timeIntervalSince(corte)))
        pasar(1)
        anotar(apurado.repaso == nil && apurado.avanceRepaso == nil && apurado.aviso == nil, "el repaso que venía en camino se descarta")

        // `Siege --repaso`: la partida de ejemplo llega terminada, con el personaje de quien juega, y su repaso se abre.
        var deAlex = Perfil(nombre: "Alex")
        deAlex.sumar(40)
        let guardadoAntes = Preferencias.cargar(de: .standard)
        let muestra = ModeloApp(muestraCon: Preferencias.Guardado(perfil: deAlex), rival: rival)
        muestra.arrancar()
        muestra.mostrarCierre()
        anotar(muestra.cierre != nil && muestra.lugar == .partida && muestra.nombreJugador == "Alex" && muestra.nivel == 1,
               "la muestra del repaso abre con una partida de ejemplo ya terminada")
        anotar(hasta(40) { muestra.repaso != nil }, "el motor la repasa entera", "\(muestra.repaso?.jugadas.count ?? 0) jugadas")
        muestra.abrirRepaso()
        anotar(muestra.enRepaso, "y el repaso se abre en su primer momento", muestra.repasando.map { "jugada \($0 + 1)" } ?? "")
        let guardadoDespues = Preferencias.cargar(de: .standard)
        anotar(guardadoAntes.perfil.datos == guardadoDespues.perfil.datos && guardadoAntes.mesa.partida.jugadas == guardadoDespues.mesa.partida.jugadas,
               "la muestra no toca lo guardado")

        print(fallas == 0 ? "\nTodo bien." : "\n\(fallas) fallas.")
        return fallas == 0
    }
}
