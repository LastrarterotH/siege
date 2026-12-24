import Foundation

// El repaso de una partida terminada: el motor, a toda su fuerza, mira cada posición y de ahí sale qué tan buena
// fue cada jugada, quién iba ganando y una frase corta que lo explica. Aquí no hay interfaz: se prueba solo.

/// Lo que el motor ve en una posición cuando juega a toda su fuerza.
struct Vistazo: Equatable, Codable {
    /// La mejor jugada, en el texto del motor. nil si no queda ninguna (mate o ahogado).
    var mejor: String?
    /// Cuánto vale la posición para quien mueve, en centésimas de peón. Los mates llevan el puntaje de `Motor.candidatas`.
    var puntaje: Int
    /// Cuánto vale la segunda mejor jugada, si hay más de una.
    var segunda: Int?

    /// En cuántas jugadas da mate quien mueve (positivo) o lo recibe (negativo); nil si no hay mate a la vista.
    var mateEn: Int? {
        if puntaje > 90_000 { return 100_000 - puntaje }
        if puntaje < -90_000 { return -(100_000 + puntaje) }
        return nil
    }

    /// El vistazo de una posición sin jugadas: no hace falta preguntarle al motor.
    static func final(de p: Posicion) -> Vistazo? {
        guard p.legales().isEmpty else { return nil }
        return Vistazo(mejor: nil, puntaje: p.enJaque ? -100_000 : 0, segunda: nil)
    }
}

/// Qué tan buena fue una jugada, de la mejor a la peor.
enum Calidad: Int, CaseIterable, Codable, Comparable {
    /// La mejor, y difícil de ver: era la única así de buena.
    case genial
    /// La misma que habría jugado el motor.
    case mejor
    /// No era la mejor, pero no regala nada.
    case buena
    /// Deja ir un poco de ventaja.
    case regular
    /// Deja ir bastante: un peón o más.
    case error
    /// Regala una pieza, la partida o un mate.
    case grave

    static func < (a: Calidad, b: Calidad) -> Bool { a.rawValue < b.rawValue }

    var nombre: String {
        switch self {
        case .genial: return "Genial"
        case .mejor: return "La mejor"
        case .buena: return "Buena"
        case .regular: return "Más o menos"
        case .error: return "Error"
        case .grave: return "Error grave"
        }
    }

    /// Si la jugada dejó ir algo: de "más o menos" para abajo.
    var floja: Bool { self >= .regular }
}

/// Un globo del repaso: una nota corta pegada a una pieza o a una casilla del tablero. Dice dónde está lo que
/// la frase cuenta: quién ataca, qué quedó sin defensa, a dónde convenía ir.
struct Nota: Equatable {
    enum Tono: Equatable {
        /// Algo que pasó en el tablero.
        case dato
        /// Lo que salió mal con la jugada: una pieza que quedó en peligro, un mate a la vista.
        case peligro
        /// Lo que convenía jugar.
        case idea
    }

    let casilla: Casilla
    let texto: String
    let tono: Tono
    /// La jugada de la que habla, para dibujarla con una flecha: la que era mejor, si es una idea, o la que ahora
    /// puede hacer el otro, si es un peligro.
    var flecha: Jugada? = nil
    /// Lo que se lee al tocar el globo: por qué. Una o dos frases que salen de lo que hay en el tablero.
    var porque: String = ""
}

/// Una jugada de la partida, ya repasada.
struct Repasada: Equatable, Identifiable {
    /// Su lugar en la partida: 0 es la primera.
    let indice: Int
    let bando: Bando
    let jugada: Jugada
    let anotada: String
    let calidad: Calidad
    /// Cuánta ventaja se fue con la jugada, de 0 a 1.
    let perdida: Double
    /// Cuánto mejor era que la segunda opción, de 0 a 1. Solo cuenta si fue la mejor: dice qué tan difícil era acertar.
    let merito: Double
    /// La jugada que prefería el motor, si era otra.
    let mejor: Jugada?
    let mejorAnotada: String?
    /// Lo que se le dice a quien repasa.
    let frase: String
    /// Los globos que van sobre el tablero, en el orden en que salen. Son pocos: tres como mucho.
    var notas: [Nota] = []
    /// El rey que quedó en jaque con la jugada.
    var jaque: Casilla? = nil

    var id: Int { indice }
}

struct Repaso: Equatable {
    let humano: Bando
    let jugadas: [Repasada]
    /// La ventaja de la persona antes de la primera jugada y después de cada una: de 0, perdido, a 1, ganado.
    let ventaja: [Double]
    /// Las piezas de cada posición, con su identidad: una lista más que las jugadas. Con ellas el tablero del repaso
    /// desliza las piezas de una jugada a otra.
    var fichas: [[Ficha]] = []

    func cuenta(_ c: Calidad, de b: Bando) -> Int { jugadas.filter { $0.bando == b && $0.calidad == c }.count }

    /// Las jugadas de la persona que vale la pena mirar, en el orden de la partida: su mejor jugada y, si los hubo,
    /// los dos errores que más le costaron. Son pocas a propósito: de tres cosas se aprende, de quince no.
    var momentos: [Int] {
        let mias = jugadas.filter { $0.bando == humano }
        var elegidas: [Int] = []
        if let mejor = mias.filter({ $0.calidad <= .mejor }).max(by: { ($0.calidad == .genial ? 1 : 0, $0.merito) < ($1.calidad == .genial ? 1 : 0, $1.merito) }) {
            elegidas.append(mejor.indice)
        }
        // Dos errores seguidos suelen ser el mismo descuido: si el consejo es igual, se queda el primero que costó más.
        var consejos = Set<String>()
        for e in mias.filter({ $0.calidad >= .error }).sorted(by: { ($0.calidad, $0.perdida) > ($1.calidad, $1.perdida) }) {
            guard consejos.count < 2, consejos.insert(e.mejorAnotada ?? e.frase).inserted else { continue }
            elegidas.append(e.indice)
        }
        return elegidas.sorted()
    }

    /// El lugar de una jugada entre los momentos: cuál es, contando desde 1, de cuántos, y si es la mejor jugada
    /// de la persona o uno de sus errores. nil si la jugada no es un momento.
    func momento(en indice: Int) -> (numero: Int, de: Int, acierto: Bool)? {
        let lista = momentos
        guard let k = lista.firstIndex(of: indice) else { return nil }
        return (k + 1, lista.count, jugadas[indice].calidad <= .mejor)
    }

    /// El momento al que se salta desde una jugada: el que sigue y, después del último, el primero.
    /// nil si no hay a dónde ir: no hay momentos, o el único es la jugada que se mira.
    func momentoSiguiente(a indice: Int) -> Int? {
        let lista = momentos
        guard let destino = lista.first(where: { $0 > indice }) ?? lista.first, destino != indice else { return nil }
        return destino
    }

    // MARK: El camino del tablero

    /// Las posiciones por las que pasa el tablero del repaso, que muestra la posición `puesta`, para llegar a la jugada
    /// `jugada`. La posición 0 es la del principio y la jugada `i` lleva de la posición `i` a la `i + 1`.
    /// - Si ya la muestra, no pasa por ninguna.
    /// - Si es la jugada que sigue, la hace; si es la anterior, deshace la de ahora. Un solo movimiento.
    /// - Si está lejos, primero acomoda las piezas como estaban justo antes y después hace la jugada: así se ve
    ///   cuál fue, en vez de aparecer ya hecha.
    static func camino(desde puesta: Int, a jugada: Int) -> [Int] {
        let destino = jugada + 1
        if puesta == destino { return [] }
        if puesta == jugada || puesta == destino + 1 { return [destino] }
        return [jugada, destino]
    }

    // MARK: Cuentas

    /// Con qué probabilidad gana quien tiene ese puntaje, de 0 a 1. Un peón de ventaja en una posición pareja pesa mucho;
    /// un peón más cuando ya se tiene una dama de ventaja casi no cambia nada.
    static func gana(_ puntaje: Int) -> Double {
        if puntaje > 90_000 { return 1 }
        if puntaje < -90_000 { return 0 }
        return 1 / (1 + exp(-0.00368208 * Double(puntaje)))
    }

    /// Para comparar cuentas del motor: un mate pesa como treinta peones, no como mil.
    private static func amplio(_ puntaje: Int) -> Int { max(-3000, min(3000, puntaje)) }

    /// Arma el repaso. `vistazos` trae uno por posición de la partida, en orden: uno más que las jugadas.
    /// Devuelve nil si no calzan.
    static func armar(partida: Partida, vistazos: [Vistazo], humano: Bando, rival: String) -> Repaso? {
        let n = partida.jugadas.count
        guard n > 0, vistazos.count == n + 1, partida.posiciones.count == n + 1 else { return nil }

        var jugadas: [Repasada] = []
        var ventaja: [Double] = []
        /// La ventaja de la persona en la posición `i`. La última sale de cómo terminó la partida: unas tablas valen
        /// la mitad para cada uno, diga lo que diga el material.
        func deLaPersona(_ i: Int) -> Double {
            // Si se acabó el tiempo, cuenta la posición y no el resultado: la última jugada no tuvo la culpa.
            if i == n, partida.bandera == nil, let final = partida.final {
                if let ganador = final.ganador { return ganador == humano ? 1 : 0 }
                return 0.5
            }
            let g = gana(vistazos[i].puntaje)
            return partida.posiciones[i].turno == humano ? g : 1 - g
        }
        ventaja.append(deLaPersona(0))

        for i in 0..<n {
            let antes = partida.posiciones[i], despues = partida.posiciones[i + 1]
            let j = partida.jugadas[i]
            let bando = antes.turno
            let v0 = vistazos[i], v1 = vistazos[i + 1]
            let mejor = v0.mejor.flatMap { Jugada(uci: $0) }
            let esLaMejor = mejor == nil || mejor == j

            let antesG = bando == humano ? ventaja[i] : 1 - ventaja[i]
            let personaDespues = deLaPersona(i + 1)
            let despuesG = bando == humano ? personaDespues : 1 - personaDespues
            let esMate = despues.enJaque && despues.legales().isEmpty
            let perdida = esLaMejor || esMate ? 0 : max(0, antesG - despuesG)
            // Lo que el otro gana de inmediato con su mejor respuesta, si la jugada además bajó la cuenta del motor:
            // así un cambio hecho a propósito para ganar más rápido no cuenta como regalo.
            var regalo = 0
            if !esLaMejor, !esMate, let r = v1.mejor.flatMap({ Jugada(uci: $0) }), let cae = despues[r.hasta], cae.tipo.valor >= 3,
               amplio(v0.puntaje) - amplio(-v1.puntaje) >= 200 {
                // Si la jugada capturó algo, eso se descuenta: cambiar alfil por alfil no es regalar.
                regalo = despues.ganancia(de: r) - (antes[j.hasta]?.tipo.valor ?? 0)
            }

            var calidad: Calidad
            if esLaMejor || esMate {
                calidad = esGenial(j, antes: antes, despues: despues, vistazo: v0, anterior: i > 0 ? partida.jugadas[i - 1] : nil)
                    ? .genial : .mejor
            } else if perdida >= 0.3 || regalo >= 5 {
                calidad = .grave
            } else if perdida >= 0.15 || regalo >= 2 {
                calidad = .error
            } else if perdida >= 0.08 {
                calidad = .regular
            } else {
                calidad = .buena
            }
            // Dejar pasar un mate en una es siempre un error, aunque igual se vaya ganando.
            if !esLaMejor, !esMate, v0.mateEn == 1, calidad < .error { calidad = .error }

            let mejorAnotada = esLaMejor ? nil : mejor.map { antes.notacion($0) }
            let dicho = Frases.comentario(calidad: calidad, jugada: j, mejor: esLaMejor ? nil : mejor, mejorAnotada: mejorAnotada,
                                          antes: antes, despues: despues, v0: v0, v1: v1, regalo: regalo, esPersona: bando == humano,
                                          rival: rival, tablas: i == n - 1 && esTablas(partida.final), indice: i)
            jugadas.append(Repasada(indice: i, bando: bando, jugada: j, anotada: partida.anotadas[i], calidad: calidad,
                                    perdida: perdida, merito: esLaMejor ? max(0, gana(v0.puntaje) - gana(v0.segunda ?? v0.puntaje)) : 0,
                                    mejor: esLaMejor ? nil : mejor, mejorAnotada: mejorAnotada, frase: dicho.frase,
                                    notas: dicho.notas, jaque: despues.enJaque ? despues.rey(de: despues.turno) : nil))
            ventaja.append(personaDespues)
        }
        return Repaso(humano: humano, jugadas: jugadas, ventaja: ventaja, fichas: Ficha.recorrido(de: partida))
    }

    private static func esTablas(_ f: Final?) -> Bool {
        switch f {
        case .none, .mate, .tiempo, .tiempoSinMate: return false
        default: return true
        }
    }

    /// Una jugada es genial si es la mejor, las demás eran mucho peores y no era de las que se ven solas:
    /// capturar algo que se gana, recapturar, salvar una pieza atacada o dar mate en una.
    private static func esGenial(_ j: Jugada, antes: Posicion, despues: Posicion, vistazo v: Vistazo, anterior: Jugada?) -> Bool {
        guard let segunda = v.segunda else { return false }
        let g = gana(v.puntaje)
        // La jugada tiene que dejar una partida jugable y las otras, una bastante peor.
        guard g >= 0.4, g - gana(segunda) >= 0.2 else { return false }
        guard v.mateEn != 1 else { return false }
        guard antes.legales().count > 3 else { return false }
        // Una captura solo cuenta si es un sacrificio: se entrega una pieza que vale más que lo capturado.
        if let cae = antes[j.hasta], let mueve = antes[j.desde] {
            if let anterior, anterior.hasta == j.hasta { return false }
            guard mueve.tipo.valor > cae.tipo.valor, antes.ganancia(de: j) < 0 else { return false }
        }
        if let pieza = antes[j.desde], antes.colgadas(de: pieza.bando).contains(j.desde) { return false }
        return true
    }
}

extension Posicion {
    /// Cuánto material gana una captura mirando solo esa casilla: todo lo capturado si nadie puede recapturar,
    /// y si no la diferencia entre lo capturado y lo que se arriesga. Cero o menos si no es una captura que gane.
    func ganancia(de j: Jugada) -> Int {
        guard let mueve = self[j.desde], let cae = self[j.hasta], cae.tipo != .rey else { return 0 }
        let recapturan = !mover(j).atacantes(de: j.hasta, por: mueve.bando.rival).isEmpty
        return recapturan ? cae.tipo.valor - mueve.tipo.valor : cae.tipo.valor
    }
}

/// Las frases y los globos del repaso. Cada uno sale de algo que se puede comprobar en el tablero o que vio el motor.
/// La frase va en el panel y cuenta qué pasó; los globos van sobre las piezas y muestran dónde.
enum Frases {
    /// El nombre de una pieza con su artículo, y el pronombre que la reemplaza.
    private static func la(_ t: Tipo) -> String { ["el peón", "el caballo", "el alfil", "la torre", "la dama", "el rey"][t.rawValue] }
    private static func una(_ t: Tipo) -> String { ["un peón", "un caballo", "un alfil", "una torre", "la dama", "el rey"][t.rawValue] }
    private static func lo(_ t: Tipo) -> String { t == .torre || t == .dama ? "la" : "lo" }
    private static func mayuscula(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    private static func aLa(_ t: Tipo) -> String { ["al peón", "al caballo", "al alfil", "a la torre", "a la dama", "al rey"][t.rawValue] }
    private static func atacada(_ t: Tipo) -> String { t == .torre || t == .dama ? "atacada" : "atacado" }
    /// La jugada escrita, sin la marca de jaque o de mate: de eso ya habla la frase.
    private static func escrita(_ j: Jugada, en p: Posicion) -> String {
        p.notacion(j).trimmingCharacters(in: CharacterSet(charactersIn: "+#"))
    }
    /// La jugada con la que quien mueve da mate en una, si la tiene.
    private static func mateEnUna(en p: Posicion) -> Jugada? {
        p.legales().first { j in
            let d = p.mover(j)
            return d.enJaque && d.legales().isEmpty
        }
    }

    /// Cuántos globos caben sobre el tablero sin taparlo.
    static let maximoDeNotas = 3

    // MARK: Los porqués

    private static let porQueCentro = "Los peones del centro ganan espacio y abren camino al alfil y a la dama."
    private static let porQueSalir = "Al principio conviene sacar caballos y alfiles: en su casilla de inicio no hacen nada."
    private static let porQueElCambio = "El programa que repasa mira más jugadas hacia adelante y ve que, después del cambio, la posición queda mejor."
    /// Lo que se dice cuando en el tablero no se ve nada que explique la jugada: la verdad.
    static let porQueElMotor = "El repaso lo hace un programa que mira muchas jugadas hacia adelante. Con esta ve una posición mejor, aunque en el tablero todavía no se note."

    /// Por qué convenía una jugada: la que prefería el motor. Cada razón sale de algo que se puede comprobar en el
    /// tablero, y van de la más fuerte a la más general: lo que la jugada hace (dar mate, capturar, salvar o proteger
    /// una pieza, dar jaque, enrocar, coronar), lo que amenaza para la jugada siguiente y, al principio de la
    /// partida, lo que enseña la apertura. Si nada de eso se ve, lo dice: el motor mira más lejos que una persona.
    static func porQueConviene(_ mejor: Jugada, en antes: Posicion, indice: Int) -> [String] {
        guard let pieza = antes[mejor.desde] else { return [porQueElMotor] }
        let bando = antes.turno
        let despues = antes.mover(mejor)
        if despues.enJaque, despues.legales().isEmpty {
            return ["Con esta jugada el rey queda en jaque y sin salida: es jaque mate."]
        }
        var razones: [String] = []

        // Lo que captura.
        var cae = antes[mejor.hasta]?.tipo
        if cae == nil, pieza.tipo == .peon, mejor.desde.columna != mejor.hasta.columna { cae = .peon }
        if let cae {
            if despues.atacantes(de: mejor.hasta, por: bando.rival).isEmpty {
                razones.append("Captura \(una(cae)) que está sin defensa: se gana sin entregar nada.")
            } else if cae.valor > pieza.tipo.valor {
                razones.append("Captura \(una(cae)) con \(una(pieza.tipo)), que vale menos: aunque después \(lo(pieza.tipo)) recapturen, se sale ganando.")
            } else if cae.valor == pieza.tipo.valor {
                razones.append("Cambia \(pieza.tipo.nombre) por \(cae.nombre): un cambio parejo.")
            }
        }
        // Lo que salva: la pieza que se mueve estaba para capturarla.
        let colgadasAntes = antes.colgadas(de: bando)
        let colgadasDespues = Set(despues.colgadas(de: bando))
        if pieza.tipo.valor >= 3, pieza.tipo != .rey, colgadasAntes.contains(mejor.desde), !colgadasDespues.contains(mejor.hasta) {
            razones.append("Saca \(la(pieza.tipo)) del peligro: donde está, \(lo(pieza.tipo)) pueden capturar.")
        }
        // Lo que protege: otra pieza propia que estaba para capturarla y con esta jugada deja de estarlo.
        func valor(_ c: Casilla) -> Int { antes[c]?.tipo.valor ?? 0 }
        if let c = colgadasAntes.filter({ $0 != mejor.desde && valor($0) >= 3 && !colgadasDespues.contains($0) && despues[$0] == antes[$0] })
            .max(by: { valor($0) < valor($1) }), let protegida = antes[c]?.tipo {
            razones.append("Protege \(la(protegida)), que está en peligro.")
        }
        if despues.enJaque {
            razones.append("Da jaque: el otro rey tiene que salvarse antes de hacer cualquier otra cosa.")
        }
        if pieza.tipo == .rey, abs(mejor.hasta.columna - mejor.desde.columna) == 2 {
            razones.append("Es el enroque: el rey queda protegido detrás de sus peones y la torre sale hacia el centro.")
        }
        if let corona = mejor.corona {
            razones.append("El peón llega al final y se convierte en \(corona.nombre).")
        }
        // Lo que amenaza: qué haría quien juega si le tocara otra vez.
        if !despues.enJaque {
            let sigue = despues.pasando()
            if let mate = mateEnUna(en: sigue) {
                var texto = "Prepara un jaque mate: si nadie lo evita, la jugada que sigue es \(escrita(mate, en: sigue))."
                // La captura que más tienta al otro: si la hace, ¿el mate sigue ahí?
                let tentadora = despues.legales().map { ($0, despues.ganancia(de: $0)) }.filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
                if let tentadora, let presa = despues[tentadora.hasta]?.tipo, mateEnUna(en: despues.mover(tentadora)) != nil {
                    texto += " Y si capturan \(la(presa)), el mate sigue ahí."
                }
                razones.append(texto)
            } else if cae == nil {
                let ya = Set(antes.colgadas(de: bando.rival))
                func vale(_ c: Casilla) -> Int { despues[c]?.tipo.valor ?? 0 }
                if let c = despues.colgadas(de: bando.rival).filter({ !ya.contains($0) && vale($0) >= 3 }).max(by: { vale($0) < vale($1) }),
                   let presa = despues[c]?.tipo {
                    razones.append("Ataca \(aLa(presa)): en la jugada siguiente se puede capturar ganando.")
                }
            }
        }
        // Al principio de la partida, lo que se le enseña a quien empieza.
        if razones.isEmpty, indice < apertura {
            let centro = [27, 28, 35, 36].contains(mejor.hasta.indice)
            let deCasa = mejor.desde.fila == (bando == .blancas ? 0 : 7) && mejor.hasta.fila != mejor.desde.fila
            if pieza.tipo == .peon, centro {
                razones.append(porQueCentro)
            } else if pieza.tipo == .caballo || pieza.tipo == .alfil, deCasa {
                razones.append(porQueSalir)
            }
        }
        return razones.isEmpty ? [porQueElMotor] : razones
    }

    /// Por qué una pieza quedó en peligro: quién la captura y por qué ese cambio sale perdiendo.
    static func porQuePeligra(_ r: Jugada, en despues: Posicion) -> String {
        guard let quien = despues[r.desde]?.tipo, let cae = despues[r.hasta] else { return "" }
        let ataca = "\(mayuscula(la(quien))) de \(r.desde.nombre) \(lo(cae.tipo)) puede capturar"
        if despues.atacantes(de: r.hasta, por: cae.bando).isEmpty {
            return "\(ataca) y ninguna pieza \(lo(cae.tipo)) defiende: se pierde sin recibir nada a cambio."
        }
        if quien.valor < cae.tipo.valor {
            let defendida = cae.tipo == .torre || cae.tipo == .dama ? "defendida" : "defendido"
            return "\(ataca). Está \(defendida), pero \(la(quien)) vale menos que \(la(cae.tipo)): en ese cambio se sale perdiendo."
        }
        return "\(ataca). Contando todo lo que ataca y lo que defiende esa casilla, el cambio sale perdiendo."
    }

    /// Por qué una captura estuvo bien: qué se ganó con ella.
    private static func porQueCaptura(_ j: Jugada, antes: Posicion, despues: Posicion) -> String {
        guard let pieza = antes[j.desde] else { return "" }
        guard let cae = antes[j.hasta] else {
            return "Es la captura al paso: un peón que avanza dos casillas y queda al lado de otro se puede capturar como si hubiera avanzado una sola."
        }
        if despues.atacantes(de: j.hasta, por: pieza.bando.rival).isEmpty { return "Estaba sin defensa: se ganó sin entregar nada." }
        if cae.tipo.valor > pieza.tipo.valor { return "Se capturó con una pieza que vale menos: aunque la recapturen, se sale ganando." }
        if cae.tipo.valor == pieza.tipo.valor { return "Un cambio parejo: las dos piezas valen lo mismo." }
        return "Capturó con una pieza que vale más, y la pueden recapturar. Aun así no es un error: el repaso mira más jugadas hacia adelante."
    }
    /// Hasta qué jugada de la partida (contando las de los dos) se comenta la apertura.
    private static let apertura = 20

    static func comentario(calidad: Calidad, jugada j: Jugada, mejor: Jugada?, mejorAnotada: String?, antes: Posicion, despues: Posicion,
                           v0: Vistazo, v1: Vistazo, regalo: Int, esPersona: Bool, rival: String, tablas: Bool, indice: Int)
        -> (frase: String, notas: [Nota]) {
        let dicho = suelto(calidad: calidad, jugada: j, mejor: mejor, mejorAnotada: mejorAnotada, antes: antes, despues: despues,
                           v0: v0, v1: v1, regalo: regalo, esPersona: esPersona, rival: rival, tablas: tablas, indice: indice)
        // Un solo globo por casilla. Si dos caen en la misma, se queda la idea: es la que enseña qué hacer.
        var notas: [Nota] = []
        for nota in dicho.notas {
            if let i = notas.firstIndex(where: { $0.casilla == nota.casilla }) {
                if nota.tono == .idea { notas[i] = nota }
            } else {
                notas.append(nota)
            }
        }
        return (dicho.frase, Array(notas.prefix(maximoDeNotas)))
    }

    private static func suelto(calidad: Calidad, jugada j: Jugada, mejor: Jugada?, mejorAnotada: String?, antes: Posicion, despues: Posicion,
                               v0: Vistazo, v1: Vistazo, regalo: Int, esPersona: Bool, rival: String, tablas: Bool, indice: Int)
        -> (frase: String, notas: [Nota]) {
        let bando = antes.turno
        let pieza = antes[j.desde]
        let capturada = antes[j.hasta]
        let esMate = despues.enJaque && despues.legales().isEmpty
        let reyDelOtro = despues.rey(de: bando.rival)

        if esMate {
            // Las dos mitades de un mate: quién ataca al rey y que el rey no tiene a dónde ir.
            var notas: [Nota] = []
            if let rey = reyDelOtro {
                if let atacante = despues.atacantes(de: rey, por: bando).first {
                    notas.append(Nota(casilla: atacante, texto: "Ataca al rey", tono: .dato, porque: "Esta pieza le da jaque al rey."))
                }
                notas.append(Nota(casilla: rey, texto: "Jaque mate: sin salida", tono: esPersona ? .dato : .peligro,
                                  porque: "El rey está en jaque y no se puede salvar: no tiene casilla libre a dónde ir, y nadie puede capturar a quien lo ataca ni ponerse en medio."))
            }
            return (esPersona ? "¡Jaque mate!" : "Jaque mate de \(rival).", notas)
        }

        if calidad.floja {
            let eraMejor = mejorAnotada.map { " Era mejor \($0)." } ?? ""
            /// El globo de lo que convenía jugar, con su flecha y su porqué. Va en la casilla de llegada; si la jugada
            /// que se hizo llegó a esa misma casilla con otra pieza, va sobre la pieza que convenía mover.
            /// `enCambio` dice qué tuvo de malo la jugada que se hizo: con eso, el porqué compara las dos.
            func idea(_ texto: String = "Mejor aquí", conOtra: String = "Mejor con esta", enCambio: String = "") -> [Nota] {
                guard let mejor else { return [] }
                var razones = Array(porQueConviene(mejor, en: antes, indice: indice).prefix(enCambio.isEmpty ? 2 : 1))
                if enCambio.isEmpty {
                    // Un cambio parejo no explica por sí solo por qué convenía: se dice de dónde sale el consejo.
                    if razones.count == 1, razones[0].hasSuffix("un cambio parejo.") { razones.append(porQueElCambio) }
                } else {
                    razones.append(enCambio)
                }
                let porque = razones.joined(separator: " ")
                if mejor.hasta == j.hasta, mejor.desde != j.desde, despues[mejor.desde] != nil {
                    return [Nota(casilla: mejor.desde, texto: conOtra, tono: .idea, flecha: mejor, porque: porque)]
                }
                return [Nota(casilla: mejor.hasta, texto: texto, tono: .idea, flecha: mejor, porque: porque)]
            }
            // Dejó pasar un mate en una.
            if v0.mateEn == 1, let mejorAnotada {
                return (esPersona ? "Tenías jaque mate con \(mejorAnotada)." : "\(rival) tenía jaque mate con \(mejorAnotada).",
                        idea("Aquí era jaque mate", conOtra: "Con esta era mate"))
            }
            if tablas, despues.legales().isEmpty {
                let ahogado = reyDelOtro.map { [Nota(casilla: $0, texto: "Sin jugadas y sin jaque", tono: .dato,
                    porque: "El rey no está en jaque, pero su bando no tiene ninguna jugada que hacer. Eso se llama ahogado y la partida termina en tablas.")] } ?? []
                return (esPersona ? "El rey de \(rival) quedó sin jugadas y sin jaque: son tablas.\(eraMejor)"
                                  : "Tu rey quedó sin jugadas y sin jaque: son tablas.",
                        ahogado + idea(enCambio: "La que se jugó dejó al otro rey sin jugadas y sin jaque, y eso son tablas."))
            }
            // Ahora el otro puede dar mate.
            if let n = v1.mateEn, n >= 1, n <= 3, (v0.mateEn ?? 0) >= 0 {
                let cuando = n == 1 ? "" : " en \(n) jugadas"
                var notas: [Nota] = []
                if let r = v1.mejor.flatMap({ Jugada(uci: $0) }) {
                    let texto = n > 1 ? "El mate empieza así" : (esPersona ? "Da mate con esta" : "Das mate con esta")
                    let como = escrita(r, en: despues)
                    let porque = n == 1 ? "Con \(como) el rey queda en jaque y sin salida: es jaque mate."
                                        : "Con \(como) empieza un ataque que termina en jaque mate en \(n) jugadas, aunque el otro bando se defienda bien."
                    notas.append(Nota(casilla: r.desde, texto: texto, tono: .peligro, flecha: r, porque: porque))
                }
                return ((esPersona ? "Con esto \(rival) puede dar jaque mate\(cuando)." : "Con esto puedes dar jaque mate\(cuando).")
                    + eraMejor, notas + idea(enCambio: "La que se jugó permite un jaque mate."))
            }
            // El otro gana una pieza con su mejor respuesta.
            if regalo >= 2, let r = v1.mejor.flatMap({ Jugada(uci: $0) }), let cae = despues[r.hasta] {
                let sola = despues.atacantes(de: r.hasta, por: bando).isEmpty
                let enCambio = "La que se jugó deja \(la(cae.tipo)) \(r.hasta == j.hasta ? "donde \(lo(cae.tipo)) capturan" : "en peligro")."
                let notas = [Nota(casilla: r.hasta, texto: sola ? "Sin defensa" : "En peligro", tono: .peligro, flecha: r,
                                  porque: porQuePeligra(r, en: despues))] + idea(enCambio: enCambio)
                if r.hasta == j.hasta {
                    return ((esPersona ? "Dejaste \(la(cae.tipo)) donde \(rival) \(lo(cae.tipo)) puede capturar."
                                       : "\(rival) dejó \(la(cae.tipo)) donde \(lo(cae.tipo)) puedes capturar.") + eraMejor, notas)
                }
                return ((esPersona ? "\(mayuscula(la(cae.tipo))) quedó en peligro: \(rival) \(lo(cae.tipo)) puede capturar."
                                   : "\(rival) descuidó \(la(cae.tipo)): \(lo(cae.tipo)) puedes capturar.") + eraMejor, notas)
            }
            // Había algo que capturar y no lo capturó.
            if let mejor, let mejorAnotada, let cae = antes[mejor.hasta], antes.ganancia(de: mejor) >= (cae.tipo == .peon ? 1 : 2) {
                return (esPersona ? "Podías capturar \(una(cae.tipo)) con \(mejorAnotada)."
                                  : "\(rival) podía capturar \(una(cae.tipo)) con \(mejorAnotada).",
                        idea("Se podía capturar", conOtra: "Mejor capturar con esta"))
            }
            // Tenía una pieza atacada y el motor la habría movido.
            if let mejor, let mejorAnotada, let suya = antes[mejor.desde], suya.tipo.valor >= 3, suya.tipo != .rey,
               antes.colgadas(de: suya.bando).contains(mejor.desde), despues[mejor.desde] == suya {
                var notas: [Nota] = []
                if despues.colgadas(de: suya.bando).contains(mejor.desde) {
                    // Quién la puede capturar: de los que la atacan, el que vale menos y de verdad puede hacerlo.
                    let legales = despues.legales()
                    let captura = despues.atacantes(de: mejor.desde, por: suya.bando.rival)
                        .sorted { (despues[$0]?.tipo.valor ?? 0) < (despues[$1]?.tipo.valor ?? 0) }
                        .compactMap { atacante in legales.first { $0.desde == atacante && $0.hasta == mejor.desde } }
                        .first
                    let ya = "Ya estaba \(atacada(suya.tipo)) y no se movió."
                    notas.append(Nota(casilla: mejor.desde, texto: "Sigue en peligro", tono: .peligro, flecha: captura,
                                      porque: captura.map { ya + " " + porQuePeligra($0, en: despues) } ?? ya))
                }
                return (esPersona ? "\(mayuscula(la(suya.tipo))) estaba en peligro y no \(lo(suya.tipo)) moviste. Era mejor \(mejorAnotada)."
                                  : "\(rival) tenía \(la(suya.tipo)) en peligro y no \(lo(suya.tipo)) movió.", notas + idea())
            }
            if let mejorAnotada {
                return (calidad == .regular ? "No está mal, pero era mejor \(mejorAnotada)." : "Había una jugada mejor: \(mejorAnotada).", idea())
            }
            return ("Había una jugada mejor.", idea())
        }

        // Una jugada que estuvo bien. Los globos muestran lo que hizo, aunque la frase hable de una sola cosa.
        let enroque = pieza?.tipo == .rey && abs(j.hasta.columna - j.desde.columna) == 2
        let salvada = pieza.map { $0.tipo.valor >= 3 && $0.tipo != .rey && antes.colgadas(de: bando).contains(j.desde)
            && !despues.colgadas(de: bando).contains(j.hasta) } ?? false
        // Lo capturado: lo que había en la casilla de llegada o, al paso, el peón de al lado.
        var cayo = capturada?.tipo
        if cayo == nil, pieza?.tipo == .peon, j.desde.columna != j.hasta.columna { cayo = .peon }

        var notas: [Nota] = []
        func anotar(_ casilla: Casilla?, _ texto: String, _ porque: String) {
            if let casilla { notas.append(Nota(casilla: casilla, texto: texto, tono: .dato, porque: porque)) }
        }
        if calidad == .genial, despues.colgadas(de: bando).contains(j.hasta) {
            anotar(j.hasta, "Parece un regalo", "Queda donde se puede capturar, pero no fue un descuido: era la mejor jugada, y capturarla sale caro.")
        } else if let corona = j.corona {
            anotar(j.hasta, (corona == .dama || corona == .torre ? "Nueva " : "Nuevo ") + corona.nombre,
                   "Un peón que llega a la última fila se convierte en otra pieza." + (corona == .dama ? " La dama es la más fuerte de todas." : ""))
        } else if let cayo {
            anotar(j.hasta, esPersona ? "Capturaste \(una(cayo))" : "Capturó tu \(cayo.nombre)", porQueCaptura(j, antes: antes, despues: despues))
        } else if enroque {
            anotar(j.hasta, "Rey protegido", "Con el enroque el rey se esconde detrás de sus peones y la torre sale hacia el centro.")
        } else if salvada, let pieza {
            anotar(j.hasta, "A salvo", "Estaba \(atacada(pieza.tipo)) y se movió a una casilla donde ya no \(lo(pieza.tipo)) pueden capturar ganando.")
        } else if pieza?.tipo == .peon, j.hasta.fila == (bando == .blancas ? 6 : 1) {
            anotar(j.hasta, "A un paso de coronar", "Si avanza una casilla más, llega al final y se convierte en dama.")
        }
        if despues.enJaque {
            anotar(reyDelOtro, "Jaque", "El rey está atacado. Hay tres maneras de salvarlo: moverlo, tapar el ataque o capturar a quien lo ataca.")
        }
        // Una pieza del otro que con esta jugada quedó para capturarla: la que más vale.
        func valor(_ c: Casilla) -> Int { despues[c]?.tipo.valor ?? 0 }
        let yaColgadas = Set(antes.colgadas(de: bando.rival))
        let amenazada = despues.colgadas(de: bando.rival).filter { !yaColgadas.contains($0) && valor($0) >= 3 }.max { valor($0) < valor($1) }
        if let amenazada, let tipo = despues[amenazada]?.tipo {
            anotar(amenazada, "Queda en peligro", "Con esta jugada quedó \(atacada(tipo)) y se puede capturar ganando.")
        }
        // Una pieza propia que estaba para capturarla y ya no: la jugada la defendió o tapó el ataque.
        let siguenColgadas = Set(despues.colgadas(de: bando))
        let librada = antes.colgadas(de: bando).filter { $0 != j.desde && !siguenColgadas.contains($0) && despues[$0] == antes[$0] && valor($0) >= 3 }
            .max { valor($0) < valor($1) }
        if let librada, let tipo = despues[librada]?.tipo {
            anotar(librada, "Ya no corre peligro", "Se podía capturar, y esta jugada \(lo(tipo)) defendió o tapó el ataque.")
        }
        // Al principio de la partida, lo que se le enseña a quien empieza: peones al centro y piezas afuera.
        if notas.isEmpty, indice < apertura, let pieza {
            let centro = [27, 28, 35, 36].contains(j.hasta.indice)
            let deCasa = j.desde.fila == (bando == .blancas ? 0 : 7) && j.hasta.fila != j.desde.fila
            if pieza.tipo == .peon, centro {
                anotar(j.hasta, "Peón al centro", porQueCentro)
            } else if pieza.tipo == .caballo || pieza.tipo == .alfil, deCasa {
                anotar(j.hasta, "Sale a jugar", porQueSalir)
            }
        }

        if calidad == .genial {
            return (esPersona ? "¡Qué jugada! Era la única así de buena, y la encontraste."
                              : "\(rival) encontró la única jugada buena.", notas)
        }
        return (buena(calidad: calidad, jugada: j, pieza: pieza, capturada: capturada, antes: antes, despues: despues,
                      salvada: salvada, enroque: enroque, esPersona: esPersona, rival: rival), notas)
    }

    /// La frase de una jugada que estuvo bien: habla de lo más importante que hizo.
    private static func buena(calidad: Calidad, jugada j: Jugada, pieza: Pieza?, capturada: Pieza?, antes: Posicion, despues: Posicion,
                              salvada: Bool, enroque: Bool, esPersona: Bool, rival: String) -> String {
        // Capturó algo que se ganaba.
        if let cae = capturada, antes.ganancia(de: j) >= (cae.tipo == .peon ? 1 : 2) {
            let gratis = despues.atacantes(de: j.hasta, por: despues.turno).isEmpty
            if gratis {
                return esPersona ? "Capturaste \(una(cae.tipo)) que estaba sin defensa."
                                 : "\(rival) capturó \(una(cae.tipo)) que estaba sin defensa."
            }
            return esPersona ? "Buen cambio: capturaste \(una(cae.tipo)) con una pieza que vale menos."
                             : "\(rival) capturó \(una(cae.tipo)) con una pieza que vale menos."
        }
        // Sacó del peligro una pieza atacada.
        if salvada, let pieza {
            return esPersona ? "Salvaste \(la(pieza.tipo)), que estaba en peligro." : "\(rival) salvó \(la(pieza.tipo))."
        }
        if enroque {
            return esPersona ? "Te enrocaste: tu rey quedó protegido." : "\(rival) se enrocó."
        }
        if j.corona != nil {
            return esPersona ? "Tu peón llegó al final y se convirtió en otra pieza." : "\(rival) coronó un peón."
        }
        if despues.enJaque {
            return esPersona ? (calidad == .mejor ? "Jaque, y además la mejor jugada." : "Jaque. Buena jugada.")
                             : "\(rival) dio jaque."
        }
        switch calidad {
        case .mejor: return esPersona ? "La mejor jugada que había." : "\(rival) jugó la mejor."
        default: return esPersona ? "Buena jugada." : "Buena jugada de \(rival)."
        }
    }
}
