import SwiftUI
import Observation

/// Lo que se guarda entre una apertura y otra.
enum Preferencias {
    static let nivel = "nivel"
    static let bando = "bando"
    static let partida = "partida"
    static let perfil = "perfil"
    static let personaje = "personaje"
    /// La persona ya armó su personaje.
    static let creado = "creado"
    /// En la partida guardada se deshizo alguna jugada.
    static let deshizo = "deshizo"
    /// La partida guardada terminó y sus puntos ya se sumaron.
    static let cobrada = "cobrada"
    /// Los sonidos están encendidos. Parten apagados.
    static let sonido = "sonido"
    /// El ritmo elegido para las próximas partidas; falta si se juega sin reloj.
    static let ritmo = "ritmo"
    /// El reloj de la partida guardada, con el tiempo que le quedaba a cada uno.
    static let reloj = "reloj"

    struct Guardado {
        var mesa = Mesa()
        var nivel = 1
        var perfil = Perfil(nombre: "")
        var personaje = DibujoPersonajes.jugador
        var creado = false
        var deshizo = false
        var cobrada = false
        var sonido = false
        var ritmo: Ritmo?
        var reloj: Reloj?
    }

    /// Lo guardado; lo que falte o no se pueda leer parte de cero.
    static func cargar(de defaults: UserDefaults) -> Guardado {
        var g = Guardado()
        g.nivel = Nivel.numero(defaults.object(forKey: nivel) as? Int ?? 1).numero
        let humano = Bando(rawValue: defaults.integer(forKey: bando)) ?? .blancas
        var partida = Partida()
        if let datos = defaults.data(forKey: Self.partida),
           let guardada = try? JSONDecoder().decode(Partida.Guardada.self, from: datos),
           let leida = Partida(guardada) {
            partida = leida
        }
        g.mesa = Mesa(partida: partida, humano: humano)
        if let datos = defaults.data(forKey: perfil), let leido = Perfil(datos: datos) { g.perfil = leido }
        if let datos = defaults.data(forKey: personaje), let leido = try? JSONDecoder().decode(Personaje.self, from: datos) {
            g.personaje = leido
        }
        g.creado = defaults.bool(forKey: creado)
        g.deshizo = defaults.bool(forKey: deshizo)
        g.cobrada = defaults.bool(forKey: cobrada)
        g.sonido = defaults.bool(forKey: sonido)
        g.ritmo = defaults.string(forKey: ritmo).flatMap(Ritmo.init(rawValue:))
        g.reloj = defaults.data(forKey: reloj).flatMap { try? JSONDecoder().decode(Reloj.self, from: $0) }
        return g
    }
}

/// En qué parte del juego está la persona.
enum Lugar: Equatable {
    /// El castillo: los ocho rivales, para elegir contra quién jugar.
    case castillo
    /// La partida: el tablero y los dos personajes.
    case partida
    /// Su personaje: cómo es y qué lleva puesto, con la tienda.
    case personaje
    /// El álbum de medallas, con el reto del día y la racha.
    case medallas
}

/// Los puntos que acaba de ganar una jugada: se muestran un momento junto al personaje.
struct Destello: Equatable, Identifiable {
    let id: Int
    let puntos: Int
}

/// Un reto del rival tal como va en la partida.
struct RetoEnJuego: Identifiable, Equatable {
    let reto: Reto
    let estado: EstadoReto
    /// La estrella de este reto ya estaba ganada antes de esta partida.
    let teniaEstrella: Bool

    var id: String { reto.id }
}

/// Algo que acaba de pasar en una casilla y se celebra un momento: chispas si hubo captura y los puntos que suben.
struct Chispa: Identifiable, Equatable {
    let id: Int
    let casilla: Casilla
    /// Los puntos que ganó la jugada; 0 si fue del rival.
    let puntos: Int
    let captura: Bool
    /// La jugada fue de quien juega: sus chispas son doradas; las del rival, grises.
    let propia: Bool

    /// Cuánto dura a la vista, en segundos.
    static let duracion = 1.0
}

/// La pista de un reto: la dice el personaje un momento.
struct Pista: Equatable, Identifiable {
    let id: Int
    let reto: String
    let texto: String
}

/// El estado de la app: la mesa, contra quién se juega, si el motor está pensando y todo lo que rodea a la partida
/// (el personaje, sus puntos, lo que lleva puesto y a quiénes ya venció).
/// La interfaz lo mira y le avisa lo que hace la persona; él conversa con el motor y guarda.
@MainActor @Observable
final class ModeloApp {
    private(set) var mesa: Mesa
    /// El nivel del rival de la partida: del 1 al 8, uno por personaje.
    private(set) var nivel: Int
    /// El motor está buscando su jugada.
    private(set) var pensando = false
    /// Algo falló con el motor: se muestra en el panel.
    private(set) var aviso: String?
    /// La persona pidió empezar de nuevo con una partida en curso: falta que confirme.
    var confirmando = false

    private(set) var lugar: Lugar
    private(set) var perfil: Perfil
    /// El personaje tal como se creó, sin lo que lleva puesto de la tienda.
    private(set) var base: Personaje
    /// La persona ya armó su personaje.
    private(set) var creado: Bool
    /// El rival elegido en el castillo.
    var elegido: Int
    /// Con qué color se va a jugar la próxima partida.
    var bandoElegido: Bando
    /// En esta partida se deshizo alguna jugada: no hay premio por jugar sin deshacer.
    private(set) var deshizo: Bool
    /// La partida terminó y sus puntos ya se sumaron.
    private(set) var cobrada: Bool
    /// El resumen de la partida que acaba de terminar.
    private(set) var cierre: Cierre?
    private(set) var destello: Destello?
    /// Lo que se celebra un momento sobre el tablero.
    private(set) var chispa: Chispa?
    /// La pista del reto que se tocó.
    private(set) var pista: Pista?
    /// El resumen de esta partida ya mostró su celebración (las estrellas que se encienden, el papel picado):
    /// si vuelve a aparecer, por ejemplo al cerrar el repaso, no la repite.
    @ObservationIgnored var cierreFestejado = false
    /// Los sonidos están encendidos.
    private(set) var sonido: Bool

    /// El ritmo con que se van a jugar las próximas partidas. nil: sin reloj, que es como parte.
    private(set) var ritmoElegido: Ritmo?
    /// El ritmo de la partida de ahora; nil si se juega sin reloj.
    private(set) var ritmo: Ritmo?
    /// Los segundos que muestra cada reloj. Cambian una vez por segundo: solo entonces se redibujan.
    private(set) var segundos: [Bando: Int] = [:]
    /// El reloj con sus fracciones. La interfaz no lo mira: mira `segundos`.
    @ObservationIgnored private(set) var reloj: Reloj?
    /// La ventana del juego ya está a la vista: mientras está la bienvenida, el reloj no corre.
    @ObservationIgnored private var relojListo = false
    @ObservationIgnored private var temporizador: Timer?
    @ObservationIgnored private var ultimoTic = 0.0
    /// Los segundos desde que se encendió el Mac, sin contar cuando duerme. El ensayo lo reemplaza para no esperar.
    @MainActor static var cronometro: () -> Double = { ProcessInfo.processInfo.systemUptime }

    @ObservationIgnored private let rival: Rival?
    @ObservationIgnored private let defaults: UserDefaults?
    /// Cada pedido al motor lleva un número: si llega una respuesta de un pedido viejo, se descarta.
    @ObservationIgnored private var pedido = 0
    @ObservationIgnored private var destellos = 0
    @ObservationIgnored private var chispas = 0
    @ObservationIgnored private var pistas = 0
    /// Los retos que ya iban logrados antes de la última jugada: así se sabe cuál se acaba de lograr.
    @ObservationIgnored private var logrados: Set<String> = []
    /// A dónde se vuelve al salir de "Mi personaje".
    @ObservationIgnored private var antesDelPersonaje: Lugar = .castillo
    /// Lo mínimo que tarda el rival en contestar, en segundos.
    @ObservationIgnored var esperaMinima = 0.5
    /// La hora de ahora. Las muestras y el ensayo la fijan: así el reto del día no depende del día en que se corren.
    @MainActor static var reloj: () -> Date = Date.init

    init(mesa: Mesa = Mesa(), nivel: Int = Nivel.porDefecto, rival: Rival? = nil, guardarEn defaults: UserDefaults? = nil,
         perfil: Perfil = Perfil(nombre: ""), personaje: Personaje = DibujoPersonajes.jugador, creado: Bool = true,
         deshizo: Bool = false, cobrada: Bool = false, lugar: Lugar = .partida, sonido: Bool = false,
         ritmoElegido: Ritmo? = nil, reloj: Reloj? = nil) {
        self.mesa = mesa
        self.nivel = Nivel.numero(nivel).numero
        self.rival = rival
        self.defaults = defaults
        self.perfil = perfil
        self.base = personaje
        self.creado = creado
        self.deshizo = deshizo
        self.cobrada = cobrada
        self.lugar = lugar
        self.sonido = sonido
        self.ritmoElegido = ritmoElegido
        self.reloj = reloj
        ritmo = reloj?.ritmo
        if let reloj { segundos = Self.visibles(reloj) }
        elegido = Nivel.numero(nivel).numero
        bandoElegido = mesa.humano
        logrados = retosLogrados()
    }

    /// El modelo con todo lo guardado. Parte donde quedó la persona: creando su personaje la primera vez,
    /// en la partida si dejó una a medias, y si no en el castillo.
    convenience init(guardado g: Preferencias.Guardado, rival: Rival?, guardarEn defaults: UserDefaults?) {
        // Quien todavía no arma su personaje empieza de cero, contra el primer rival: una partida de antes no cuenta.
        let mesa = g.creado ? g.mesa : Mesa(humano: g.mesa.humano)
        let aMedias = mesa.partida.enCurso && !mesa.partida.jugadas.isEmpty
        self.init(mesa: mesa, nivel: g.creado ? g.nivel : 1, rival: rival, guardarEn: defaults, perfil: g.perfil,
                  personaje: g.personaje, creado: g.creado, deshizo: g.creado && g.deshizo, cobrada: g.creado && g.cobrada,
                  lugar: !g.creado ? .personaje : (aMedias ? .partida : .castillo), sonido: g.sonido,
                  ritmoElegido: g.ritmo, reloj: g.creado ? g.reloj : nil)
        if !aMedias { elegido = min(Elenco.todos.count, perfil.nivelAbierto) }
    }

    /// `Siege --repaso`: una partida de ejemplo recién terminada contra el primer rival, con el nombre y el personaje
    /// de quien juega, para mirar el repaso sin jugar una entera. No guarda nada: lo que pase ahí se pierde al cerrar.
    convenience init(muestraCon g: Preferencias.Guardado, rival: Rival?) {
        self.init(mesa: Muestras.mesaDeRepaso, nivel: 1, rival: rival, guardarEn: nil, perfil: g.perfil, personaje: g.personaje,
                  sonido: g.sonido)
    }

    var nivelActual: Nivel { Nivel.numero(nivel) }
    /// El rival de la partida.
    var contrincante: Contrincante { Elenco.nivel(nivel) }
    var relato: Relato { mesa.relato(pensando: pensando, rival: contrincante.nombre) }
    /// Las caras de los dos personajes, lo que dicen y las piezas en peligro.
    var escena: Escena { mesa.escena(pensando: pensando, rival: contrincante) }
    /// El personaje de quien juega, con lo que lleva puesto.
    var jugador: Personaje { Tienda.vestir(base, con: perfil) }
    var fondoJugador: UInt32 { Vestidor.fondo(de: base) }
    /// Cómo se llama quien juega; mientras no se ponga nombre, "Tú".
    var nombreJugador: String { perfil.nombre.isEmpty ? "Tú" : perfil.nombre }
    /// Los puntos que lleva la partida. Se suman al perfil cuando termina.
    var marcador: Marcador { Puntos.marcador(de: mesa.partida, humano: mesa.humano) }
    /// Hay una partida empezada y sin terminar.
    var partidaAMedias: Bool { mesa.partida.enCurso && !mesa.partida.jugadas.isEmpty }

    /// Los tres retos del rival y cómo van. Con la partida ya cobrada, quedan como los dejó el cierre.
    var retos: [RetoEnJuego] {
        if let cierre {
            return cierre.retos.map {
                RetoEnJuego(reto: $0.reto, estado: $0.logrado ? .logrado : .fallado, teniaEstrella: $0.teniaEstrella)
            }
        }
        return Retos.de(nivel: nivel).map {
            RetoEnJuego(reto: $0, estado: $0.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo),
                        teniaEstrella: perfil.tieneEstrella($0))
        }
    }

    private func retosLogrados() -> Set<String> {
        var ids = Set(Retos.de(nivel: nivel)
            .filter { $0.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo) == .logrado }.map(\.id))
        let dia = retoDelDia
        if dia.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo) == .logrado { ids.insert(dia.id) }
        return ids
    }

    // MARK: El reto del día

    /// El día de hoy, contado como `Dia.numero`.
    var hoy: Int { Dia.numero(de: Self.reloj()) }
    var retoDelDia: Reto { RetoDelDia.de(dia: hoy) }
    /// Los días seguidos que lleva cumpliendo el reto del día.
    var racha: Int { perfil.racha(hoy: hoy) }

    /// El reto del día y cómo va en esta partida. Si ya se cumplió hoy en otra partida, va con su estrella puesta.
    var retoDelDiaEnJuego: RetoEnJuego {
        let reto = retoDelDia
        if let cierre {
            let ahora = cierre.retoDelDia != nil
            return RetoEnJuego(reto: reto, estado: ahora ? .logrado : .fallado, teniaEstrella: !ahora && perfil.cumplioElDia(hoy))
        }
        return RetoEnJuego(reto: reto, estado: reto.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo),
                           teniaEstrella: perfil.cumplioElDia(hoy))
    }

    /// Lo que dice el personaje de quien juega: la pista que pidió o, si no, lo que le pasa en la partida.
    var dichoJugador: String { pista?.texto ?? escena.dichoJugador }

    /// La persona toca un reto: su personaje le dice por qué conviene. Otro toque en el mismo la quita.
    func pedirPista(_ reto: Reto) {
        if pista?.reto == reto.id {
            pista = nil
            return
        }
        pistas += 1
        let esta = pistas
        pista = Pista(id: esta, reto: reto.id, texto: reto.pista)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(6))
            guard let self, self.pista?.id == esta else { return }
            self.pista = nil
        }
    }

    // MARK: Sonido

    /// Enciende o apaga los sonidos, y lo recuerda.
    func alternarSonido() {
        sonido.toggle()
        defaults?.set(sonido, forKey: Preferencias.sonido)
        guard sonido else { return }
        Sonidos.preparar()
        Sonidos.tocar(.estrella)
    }

    private func sonar(_ s: Sonido) {
        if sonido { Sonidos.tocar(s) }
    }

    /// Los sonidos de la partida solo se oyen con la partida a la vista: si el rival contesta mientras se mira
    /// el castillo o el personaje, no suena nada.
    private func sonarEnPartida(_ s: Sonido) {
        if lugar == .partida { sonar(s) }
    }

    /// Las estrellas de los retos ya logrados en una partida que se deja sin terminar se guardan igual, con sus
    /// puntos: lo que se vio dorado no se pierde. Los puntos de las jugadas sí se van con la partida.
    private func guardarEstrellasLogradas() {
        guard !cobrada, mesa.partida.enCurso, !mesa.partida.jugadas.isEmpty else { return }
        var nuevas = 0
        for reto in Retos.de(nivel: nivel) where reto.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo) == .logrado {
            if perfil.ganarEstrella(reto) { nuevas += 1 }
        }
        var puntos = nuevas * Retos.puntosPorEstrella
        // El reto del día cumplido también queda: la racha no se corta por dejar la partida.
        let dia = retoDelDia
        if dia.estado(en: mesa.partida, humano: mesa.humano, deshizo: deshizo) == .logrado, perfil.cumplirElDia(hoy) {
            puntos += RetoDelDia.puntos
        }
        guard puntos > 0 else { return }
        perfil.sumar(puntos)
        guardarPerfil()
    }

    /// Si ese rival ya se puede enfrentar: solo venciendo a los anteriores, de a uno. No hay atajo.
    func abierto(_ n: Int) -> Bool { perfil.abierto(n) }

    /// Al abrir: arranca el motor y, si le toca a él, lo pone a pensar.
    func arrancar() {
        guard let rival else {
            aviso = "Falta el motor de ajedrez dentro de la app: no hay rival."
            return
        }
        rival.preparar()
        if sonido { Sonidos.preparar() }
        turnoDelMotor()
    }

    /// Solo para las muestras dibujadas: deja el panel como cuando el rival está pensando.
    func mostrarPensando() { pensando = mesa.turnoMotor }

    /// Solo para las muestras dibujadas: deja a la vista lo que se celebra tras la última jugada, sin que se vaya.
    func mostrarChispa() {
        guard let j = mesa.partida.ultima, mesa.partida.posiciones.count >= 2 else { return }
        let p = mesa.partida, n = p.jugadas.count
        let propia = p.posiciones[n - 1].turno == mesa.humano
        let logros = Puntos.logros(de: j, antes: p.posiciones[n - 1], despues: p.posiciones[n])
        let captura = logros.contains { if case .captura = $0 { return true } else { return false } }
        chispa = Chispa(id: 0, casilla: j.hasta, puntos: propia ? logros.reduce(0) { $0 + $1.puntos } : 0, captura: captura,
                        propia: propia)
    }

    /// Solo para las muestras dibujadas: deja a la vista la pista de un reto, sin que se vaya.
    func mostrarPista(_ reto: Reto) { pista = Pista(id: 0, reto: reto.id, texto: reto.pista) }

    // MARK: El reloj

    private static func visibles(_ r: Reloj) -> [Bando: Int] {
        [.blancas: Reloj.visibles(r.restante(.blancas)), .negras: Reloj.visibles(r.restante(.negras))]
    }

    /// Con qué reloj se juegan las próximas partidas; nil, sin reloj. La partida a medias sigue con el suyo.
    func elegirRitmo(_ r: Ritmo?) {
        ritmoElegido = r
        if let r { defaults?.set(r.rawValue, forKey: Preferencias.ritmo) } else { defaults?.removeObject(forKey: Preferencias.ritmo) }
    }

    /// El reloj de ese bando está corriendo o, en pausa, es el que va a correr.
    func correReloj(_ b: Bando) -> Bool { ritmo != nil && mesa.partida.enCurso && mesa.partida.actual.turno == b }

    /// El tiempo corre con la partida a la vista. En el castillo, en el personaje o con la app cerrada queda en pausa.
    private var relojAndando: Bool { relojListo && reloj != nil && lugar == .partida && mesa.partida.enCurso }

    /// La ventana del juego ya se ve: desde ahora el reloj puede correr.
    func empezarReloj() {
        relojListo = true
        ultimoTic = Self.cronometro()
        guard temporizador == nil else { return }
        // En los modos comunes: arrastrar una pieza no detiene el reloj.
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tic() } }
        t.tolerance = 0.02
        RunLoop.main.add(t, forMode: .common)
        temporizador = t
    }

    /// Le descuenta a quien le toca lo que pasó desde la última vez. Si se le acabó, la partida termina.
    func tic() {
        let ahora = Self.cronometro()
        let paso = ahora - ultimoTic
        ultimoTic = ahora
        guard relojAndando else { return }
        let b = mesa.partida.actual.turno
        reloj?.correr(b, paso)
        mostrarReloj()
        guard reloj?.cayo(b) == true else { return }
        confirmando = false
        soltarMotor()
        withAnimation(Diseno.cambio) { mesa.caerBandera(b) }
        guardar()
        cobrarSiTermino()
    }

    /// Ese bando acaba de jugar: se detiene su reloj y se le suman sus segundos. El `tic` de antes ya contó su tiempo.
    private func completarReloj(_ b: Bando) {
        guard reloj != nil else { return }
        reloj?.completar(b)
        mostrarReloj()
    }

    private func mostrarReloj() {
        guard let reloj else { return }
        let ahora = Self.visibles(reloj)
        if ahora != segundos { segundos = ahora }
    }

    private func ponerReloj(_ r: Ritmo?) {
        reloj = r.map(Reloj.init)
        ritmo = r
        segundos = reloj.map(Self.visibles) ?? [:]
        ultimoTic = Self.cronometro()
    }

    /// Solo para las muestras dibujadas: a quien le toca se le acaba el tiempo.
    func perderPorTiempo() {
        mesa.caerBandera(mesa.partida.actual.turno)
        cobrarSiTermino()
    }

    /// Al salir: guarda el tiempo que le queda a cada uno.
    func guardarReloj() {
        tic()
        guardar()
    }

    // MARK: Lo que hace la persona en el tablero

    /// Aprieta una casilla. Devuelve si con eso movió.
    @discardableResult
    func apretar(_ c: Casilla) -> Bool {
        confirmando = false
        tic()
        return despues(mesa.apretar(c))
    }

    /// Suelta sobre una casilla, o fuera del tablero. Devuelve si con eso movió.
    @discardableResult
    func soltar(en c: Casilla?) -> Bool {
        tic()
        return despues(mesa.soltar(en: c))
    }

    func coronar(_ tipo: Tipo) {
        tic()
        despues(mesa.coronar(tipo))
    }
    func cancelarCoronacion() { mesa.cancelarCoronacion() }

    @discardableResult
    private func despues(_ jugada: Jugada?) -> Bool {
        guard let jugada else { return false }
        completarReloj(mesa.humano)
        pista = nil
        festejar(jugada, propia: true)
        guardar()
        cobrarSiTermino()
        turnoDelMotor()
        return true
    }

    /// Lo que se ve y se oye después de una jugada ya hecha: los puntos que ganó, las chispas de una captura
    /// y un solo sonido, el de lo más importante que pasó.
    private func festejar(_ jugada: Jugada, propia: Bool) {
        let p = mesa.partida
        let n = p.jugadas.count
        guard n >= 1 else { return }
        let antes = p.posiciones[n - 1], ahora = p.posiciones[n]
        let logros = Puntos.logros(de: jugada, antes: antes, despues: ahora)
        let puntos = propia ? logros.reduce(0) { $0 + $1.puntos } : 0
        let captura = logros.contains { if case .captura = $0 { return true } else { return false } }
        if puntos > 0 { mostrar(puntos) }
        if captura || puntos > 0 { chispear(en: jugada.hasta, puntos: puntos, captura: captura, propia: propia) }

        let logradosAhora = retosLogrados()
        // Suena a estrella solo la que es nueva: repetir un reto que ya se tenía no trae otra.
        let estrella = logradosAhora.subtracting(logrados).contains { id in
            if let reto = Retos.reto(id) { return !perfil.tieneEstrella(reto) }
            return RetoDelDia.reto(id) != nil && !perfil.cumplioElDia(hoy)
        }
        logrados = logradosAhora
        // El final de la partida tiene su propio sonido: lo pone el cobro.
        guard p.enCurso else { return }
        if estrella {
            sonarEnPartida(.estrella)
        } else if ahora.enJaque {
            sonarEnPartida(.jaque)
        } else if captura {
            sonarEnPartida(.captura)
        } else {
            sonarEnPartida(propia ? .mover : .moverRival)
        }
    }

    private func chispear(en casilla: Casilla, puntos: Int, captura: Bool, propia: Bool) {
        chispas += 1
        let esta = chispas
        chispa = Chispa(id: esta, casilla: casilla, puntos: puntos, captura: captura, propia: propia)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Chispa.duracion))
            guard let self, self.chispa?.id == esta else { return }
            self.chispa = nil
        }
    }

    private func mostrar(_ puntos: Int) {
        destellos += 1
        let este = destellos
        destello = Destello(id: este, puntos: puntos)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            guard let self, self.destello?.id == este else { return }
            withAnimation(.easeOut(duration: 0.25)) { self.destello = nil }
        }
    }

    /// Cambia el nivel del rival sin tocar la partida.
    func elegirNivel(_ n: Int) {
        nivel = Nivel.numero(n).numero
        defaults?.set(nivel, forKey: Preferencias.nivel)
        logrados = retosLogrados()
    }

    /// Pasa a jugar con el otro bando desde la posición actual. Si con eso le toca al motor, juega él.
    func elegirBando(_ b: Bando) {
        guard b != mesa.humano else { return }
        confirmando = false
        soltarMotor()
        soltarRepaso()
        mesa.cambiarLado()
        bandoElegido = b
        defaults?.set(b.rawValue, forKey: Preferencias.bando)
        logrados = retosLogrados()
        turnoDelMotor()
    }

    /// Se puede deshacer mientras la partida sigue: una vez terminada y cobrada, se juega la revancha.
    /// Con reloj no se deshace, como en un torneo.
    var puedeDeshacer: Bool { ritmo == nil && mesa.puedeDeshacer && mesa.partida.enCurso }

    func deshacer() {
        guard puedeDeshacer else { return }
        confirmando = false
        soltarMotor()
        mesa.deshacer()
        deshizo = true
        destello = nil
        chispa = nil
        pista = nil
        logrados = retosLogrados()
        guardar()
        turnoDelMotor()
    }

    /// La persona pide empezar de nuevo. Si hay una partida en curso con jugadas, primero se le pregunta.
    func pedirNueva() {
        if partidaAMedias {
            confirmando = true
        } else {
            nueva()
        }
    }

    /// Empieza otra partida contra el mismo rival y con el mismo color.
    func nueva() {
        guardarEstrellasLogradas()
        empezar(con: ritmo)
    }

    private func empezar(con r: Ritmo?) {
        confirmando = false
        soltarMotor()
        soltarRepaso()
        mesa.nueva()
        ponerReloj(r)
        rival?.nuevaPartida()
        deshizo = false
        cobrada = false
        cierre = nil
        destello = nil
        chispa = nil
        pista = nil
        logrados = retosLogrados()
        guardar()
        turnoDelMotor()
    }

    // MARK: El castillo

    /// Empieza una partida contra el rival de ese nivel, con el color elegido. No hace nada si el rival sigue cerrado.
    func jugar(contra n: Int) {
        guard abierto(n) else { return }
        soltarMotor()
        // Antes de cambiar de rival: las estrellas de la partida que se deja son de sus retos, no de los del nuevo.
        guardarEstrellasLogradas()
        nivel = Nivel.numero(n).numero
        elegido = nivel
        if mesa.humano != bandoElegido { mesa.cambiarLado() }
        lugar = .partida
        empezar(con: ritmoElegido)
    }

    /// Vuelve a la partida que quedó a medias.
    func seguir() {
        confirmando = false
        lugar = .partida
    }

    /// Otra partida contra el mismo rival.
    func revancha() { jugar(contra: nivel) }

    /// El rival que sigue al de la partida, si existe y ya está abierto.
    var siguienteRival: Contrincante? {
        guard nivel < Elenco.todos.count, abierto(nivel + 1) else { return nil }
        return Elenco.nivel(nivel + 1)
    }

    func irAlCastillo() {
        confirmando = false
        // Con una partida a medias se muestra su rival; si no, el siguiente por vencer.
        elegido = partidaAMedias ? nivel : (cierre?.abierto ?? elegido)
        lugar = .castillo
    }

    /// El álbum de medallas. Se vuelve con "Castillo".
    func irAMedallas() {
        confirmando = false
        lugar = .medallas
    }

    // MARK: El personaje y la tienda

    func irAPersonaje() {
        guard lugar != .personaje else { return }
        confirmando = false
        antesDelPersonaje = lugar
        lugar = .personaje
    }

    /// Sale de "Mi personaje". La primera vez, el personaje queda creado y se pasa al castillo.
    func cerrarPersonaje() {
        guard lugar == .personaje else { return }
        lugar = creado ? antesDelPersonaje : .castillo
        creado = true
        guardarPerfil()
    }

    /// Cambia cómo es el personaje: la cara, el pelo, los colores.
    func retocar(_ cambio: (inout Personaje) -> Void) {
        cambio(&base)
        guardarPerfil()
    }

    func nombrar(_ nombre: String) {
        perfil.nombre = String(nombre.prefix(14))
        guardarPerfil()
    }

    /// Lo compra y se lo pone. Devuelve si alcanzaron los puntos.
    @discardableResult
    func comprar(_ a: Articulo) -> Bool {
        guard perfil.comprar(a) else { return false }
        perfil.poner(a)
        guardarPerfil()
        sonar(.premio)
        return true
    }

    /// Se pone algo que ya tiene; si ya lo llevaba puesto, se lo quita.
    func alternar(_ a: Articulo) {
        if perfil.puesto(a.categoria) == a.id {
            perfil.quitar(a.categoria)
        } else {
            perfil.poner(a)
        }
        guardarPerfil()
    }

    // MARK: El final de la partida

    /// Si la partida terminó y todavía no se cobró, suma sus puntos, la registra y entrega los premios.
    private func cobrarSiTermino() {
        guard !cobrada, let resumen = perfil.cobrar(mesa.partida, humano: mesa.humano, nivel: nivel, deshizo: deshizo, hoy: hoy)
        else { return }
        cobrada = true
        destello = nil
        pista = nil
        switch resumen.resultado {
        case .victoria: sonarEnPartida(.victoria)
        case .derrota: sonarEnPartida(.derrota)
        case .tablas: sonarEnPartida(.tablas)
        }
        cierreFestejado = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.5)) { cierre = resumen }
        guardar()
        guardarPerfil()
        prepararRepaso()
    }

    /// Solo para las muestras dibujadas: cobra la partida ya terminada con la que se armó el modelo.
    func mostrarCierre() { cobrarSiTermino() }

    /// Cierra el resumen para mirar el tablero como quedó.
    func ocultarCierre() { cierre = nil }

    // MARK: El repaso

    /// El repaso de la partida terminada, cuando el motor ya la miró entera.
    private(set) var repaso: Repaso?
    /// Cuánto lleva mirado el motor, de 0 a 1; nil si no está mirando la partida.
    private(set) var avanceRepaso: Double?
    /// La jugada del repaso que se está mirando; nil si el repaso está cerrado.
    private(set) var repasando: Int? {
        didSet { explicada = nil }
    }
    /// El letrero del tablero del repaso cuyo porqué está a la vista: su lugar entre los de la jugada. nil si ninguno.
    private(set) var explicada: Int?
    /// Cada repaso que se le pide al motor lleva un número: si llega uno viejo, se descarta.
    @ObservationIgnored private var pedidoRepaso = 0

    /// El repaso está a la vista: el tablero muestra una jugada ya hecha y las flechas del teclado pasan a otra.
    var enRepaso: Bool { lugar == .partida && repaso != nil && repasando != nil }

    /// Al terminar la partida, el motor la mira entera mientras la persona lee el resumen.
    private func prepararRepaso() {
        let partida = mesa.partida
        guard let rival, repaso == nil, avanceRepaso == nil, !partida.enCurso, !partida.jugadas.isEmpty else { return }
        pedidoRepaso += 1
        let este = pedidoRepaso
        let humano = mesa.humano, nombre = contrincante.nombreCorto
        avanceRepaso = 0
        rival.repasar(partida, avance: { [weak self] avance in
            MainActor.assumeIsolated {
                guard let self, este == self.pedidoRepaso else { return }
                self.avanceRepaso = avance
            }
        }, alTerminar: { [weak self] vistazos in
            MainActor.assumeIsolated {
                guard let self, este == self.pedidoRepaso else { return }
                self.avanceRepaso = nil
                self.repaso = vistazos.flatMap { Repaso.armar(partida: partida, vistazos: $0, humano: humano, rival: nombre) }
            }
        })
    }

    /// Deja el repaso: con otra partida ya no sirve. Si el motor todavía la estaba mirando, lo corta.
    private func soltarRepaso() {
        pedidoRepaso += 1
        if avanceRepaso != nil { rival?.cortarRepaso() }
        avanceRepaso = nil
        repaso = nil
        repasando = nil
    }

    /// Abre el repaso en su primer momento o, si no hay ninguno, en la primera jugada.
    /// No hace nada si el motor todavía no termina de mirar la partida.
    func abrirRepaso() {
        guard let repaso, lugar == .partida else { return }
        confirmando = false
        repasando = repaso.momentos.first ?? 0
    }

    /// Pasa a otra jugada del repaso; más allá de la primera o de la última, se queda en ella.
    func repasar(_ jugada: Int) {
        guard let repaso, repasando != nil else { return }
        repasando = max(0, min(repaso.jugadas.count - 1, jugada))
    }

    /// Salta al momento clave que sigue; después del último, vuelve al primero.
    func repasarMomento() {
        guard let repaso, let i = repasando, let destino = repaso.momentoSiguiente(a: i) else { return }
        repasando = destino
    }

    /// Muestra el porqué de un letrero de la jugada que se mira. Tocar el mismo otra vez, o pasar nil, lo cierra.
    func explicar(_ letrero: Int?) {
        guard let repaso, let i = repasando, i < repaso.jugadas.count, let letrero, letrero != explicada,
              repaso.jugadas[i].notas.indices.contains(letrero), !repaso.jugadas[i].notas[letrero].porque.isEmpty
        else {
            explicada = nil
            return
        }
        explicada = letrero
    }

    /// Cierra el repaso: vuelve el resumen de la partida.
    func cerrarRepaso() { repasando = nil }

    /// Solo para las muestras dibujadas: deja puesto un repaso ya hecho y, si se da una jugada, lo abre en ella.
    func mostrarRepaso(_ r: Repaso, jugada: Int? = nil, porque: Int? = nil) {
        repaso = r
        avanceRepaso = nil
        repasando = jugada.map { max(0, min(r.jugadas.count - 1, $0)) }
        explicada = porque
    }

    /// Solo para las muestras dibujadas: deja el resumen como cuando el motor va a medio mirar la partida.
    func mostrarRepasoEnCamino(_ avance: Double) {
        repaso = nil
        repasando = nil
        avanceRepaso = avance
    }

    // MARK: El motor

    private func soltarMotor() {
        pedido += 1
        if pensando { rival?.cancelar() }
        pensando = false
        aviso = nil
    }

    private func turnoDelMotor() {
        guard mesa.turnoMotor else {
            pensando = false
            return
        }
        guard let rival else { return }
        pedido += 1
        let este = pedido
        pensando = true
        aviso = nil
        let partida = mesa.partida
        rival.pedir(fen: partida.inicial.fen, jugadas: partida.jugadas.map(\.uci), nivel: nivelActual,
                    esperaMinima: esperaMinima) { [weak self] resultado in
            MainActor.assumeIsolated {
                guard let self, este == self.pedido else { return }
                // Primero se cuenta lo que pensó: si con eso se le acabó el tiempo, su jugada ya no vale.
                self.tic()
                guard este == self.pedido else { return }
                self.pensando = false
                switch resultado {
                case .success(let texto):
                    var jugo = false
                    if let j = Jugada(uci: texto) {
                        withAnimation(Diseno.deslizar) { jugo = self.mesa.jugarMotor(j) }
                    }
                    if jugo, let j = Jugada(uci: texto) {
                        self.completarReloj(self.mesa.humano.rival)
                        self.festejar(j, propia: false)
                        self.guardar()
                        self.cobrarSiTermino()
                    } else {
                        self.aviso = "El rival propuso una jugada que no vale. " + self.remedio
                    }
                case .failure:
                    self.aviso = "No pude hablar con el rival. " + self.remedio
                }
            }
        }
    }

    /// Qué probar si el motor falla. Con reloj no se deshace.
    private var remedio: String { ritmo == nil ? "Prueba con Deshacer o empieza de nuevo." : "Empieza de nuevo." }

    // MARK: Guardar

    private func guardar() {
        guard let defaults else { return }
        if let datos = try? JSONEncoder().encode(mesa.partida.guardada) { defaults.set(datos, forKey: Preferencias.partida) }
        defaults.set(mesa.humano.rawValue, forKey: Preferencias.bando)
        defaults.set(nivel, forKey: Preferencias.nivel)
        defaults.set(deshizo, forKey: Preferencias.deshizo)
        defaults.set(cobrada, forKey: Preferencias.cobrada)
        if let reloj, let datos = try? JSONEncoder().encode(reloj) {
            defaults.set(datos, forKey: Preferencias.reloj)
        } else {
            defaults.removeObject(forKey: Preferencias.reloj)
        }
    }

    private func guardarPerfil() {
        guard let defaults else { return }
        if let datos = perfil.datos { defaults.set(datos, forKey: Preferencias.perfil) }
        if let datos = try? JSONEncoder().encode(base) { defaults.set(datos, forKey: Preferencias.personaje) }
        defaults.set(creado, forKey: Preferencias.creado)
    }
}
