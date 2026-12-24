import CoreGraphics
import Foundation

/// Dónde cae cada casilla en un tablero dibujado, con el origen arriba a la izquierda.
/// La usan la vista, para dibujar, y el ensayo de gestos, para saber dónde hacer clic.
enum Tablero {
    /// El rectángulo de una casilla en un tablero de `lado` puntos, con el bando `abajo` del lado de la persona.
    static func rect(_ c: Casilla, lado: CGFloat, abajo: Bando) -> CGRect {
        let paso = lado / 8
        let columna = abajo == .blancas ? c.columna : 7 - c.columna
        let desdeArriba = abajo == .blancas ? 7 - c.fila : c.fila
        return CGRect(x: CGFloat(columna) * paso, y: CGFloat(desdeArriba) * paso, width: paso, height: paso)
    }

    static func centro(_ c: Casilla, lado: CGFloat, abajo: Bando) -> CGPoint {
        let r = rect(c, lado: lado, abajo: abajo)
        return CGPoint(x: r.midX, y: r.midY)
    }

    /// La casilla que hay bajo un punto, o nil si el punto cae fuera del tablero.
    static func casilla(en p: CGPoint, lado: CGFloat, abajo: Bando) -> Casilla? {
        guard lado > 0, p.x >= 0, p.y >= 0, p.x < lado, p.y < lado else { return nil }
        let paso = lado / 8
        let columna = min(7, Int(p.x / paso)), desdeArriba = min(7, Int(p.y / paso))
        return abajo == .blancas ? Casilla(columna: columna, fila: 7 - desdeArriba)
                                 : Casilla(columna: 7 - columna, fila: desdeArriba)
    }

    /// Las casillas donde se ofrecen las cuatro piezas al coronar: parten en la casilla de llegada y siguen hacia
    /// el centro del tablero por la misma columna. El orden es dama, torre, alfil, caballo.
    static let piezasDeCorona: [Tipo] = [.dama, .torre, .alfil, .caballo]
    static func casillasDeCorona(en llegada: Casilla) -> [Casilla] {
        let paso = llegada.fila == 7 ? -1 : 1
        return (0..<4).map { Casilla(columna: llegada.columna, fila: llegada.fila + paso * $0) }
    }
}

/// Las columnas de la gráfica del repaso: una por jugada, repartidas a lo ancho con los bordes en puntos enteros,
/// para que se vean nítidas. Las usan la vista, para dibujar, y el clic, para saber qué jugada se tocó.
enum Columnas {
    /// Dónde empieza la columna `i` de `n`; con `i == n`, dónde termina la última.
    static func borde(_ i: Int, de n: Int, ancho: CGFloat) -> CGFloat {
        guard n > 0 else { return 0 }
        return (ancho * CGFloat(i) / CGFloat(n)).rounded()
    }

    /// La columna que hay bajo un punto. Más allá de un borde vale la primera o la última: así se puede arrastrar
    /// sobre la gráfica sin cuidar dónde se suelta.
    static func indice(en x: CGFloat, de n: Int, ancho: CGFloat) -> Int? {
        guard n > 0, ancho > 0 else { return nil }
        if x <= 0 { return 0 }
        if x >= ancho { return n - 1 }
        var i = min(n - 1, Int(x * CGFloat(n) / ancho))
        while i > 0, x < borde(i, de: n, ancho: ancho) { i -= 1 }
        while i < n - 1, x >= borde(i + 1, de: n, ancho: ancho) { i += 1 }
        return i
    }
}

/// Dónde va cada globo del repaso sobre el tablero. Un globo es una caja con una cola que toca la pieza de la que
/// habla. Va encima de ella si ahí no tapa nada; si no, debajo o a un costado. Encima y debajo se puede correr
/// a los lados hasta donde la cola lo deja. No hay interfaz aquí: se prueba solo.
enum Globos {
    /// El alto de la caja y el largo de la cola.
    static let alto: CGFloat = 24
    static let cola: CGFloat = 6
    /// Lo menos que queda entre la cola y una esquina de la caja, cuando la cola sale por arriba o por abajo.
    static let esquina: CGFloat = 13
    /// Lo menos que queda entre un globo y el borde del tablero, y entre dos globos.
    static let margen: CGFloat = 3

    /// De qué lado de su pieza queda la caja.
    enum Lado: CaseIterable { case encima, debajo, izquierda, derecha }

    struct Puesto: Equatable {
        /// La caja del globo, sin la cola.
        let caja: CGRect
        /// La punta de la cola: toca la pieza.
        let punta: CGPoint

        var lado: Lado {
            if punta.y >= caja.maxY { return .encima }
            if punta.y <= caja.minY { return .debajo }
            return punta.x >= caja.maxX ? .izquierda : .derecha
        }

        /// Todo lo que ocupa: la caja y la cola.
        var marco: CGRect {
            let x0 = min(caja.minX, punta.x), y0 = min(caja.minY, punta.y)
            return CGRect(x: x0, y: y0, width: max(caja.maxX, punta.x) - x0, height: max(caja.maxY, punta.y) - y0)
        }
    }

    /// Dónde va el recuadro con el porqué de un globo: pegado a su caja, del lado que menos tape. Primero se prueba
    /// el lado contrario a la cola, que es el que queda más lejos de la pieza; después los otros.
    /// - Parameters:
    ///   - tamano: el ancho y el alto del recuadro.
    ///   - evitar: lo que conviene dejar a la vista: la pieza de la que se habla, las flechas, los otros globos.
    ///   - piezas: las demás casillas con pieza. Pesan menos: si hay que tapar algo, que sea lo menos posible.
    static func recuadro(de puesto: Puesto, tamano: CGSize, lado: CGFloat, evitar: [CGRect] = [], piezas: [CGRect] = []) -> CGRect {
        let separa: CGFloat = 6
        let caja = puesto.caja, w = tamano.width, h = tamano.height
        func dentro(_ v: CGFloat, _ largo: CGFloat) -> CGFloat { max(margen, min(lado - margen - largo, v)).rounded() }
        let x = dentro(caja.midX - w / 2, w)
        // A un costado, el recuadro se aleja de la pieza: si la caja está encima de ella, crece hacia arriba.
        let y: CGFloat
        switch puesto.lado {
        case .encima: y = dentro(caja.maxY - h, h)
        case .debajo: y = dentro(caja.minY, h)
        default: y = dentro(caja.midY - h / 2, h)
        }
        // Cada lado tiene dos lugares: pegado a la caja, o un poco más allá, con el borde en la raya entre dos casillas.
        // Así, si hay que tapar piezas, se tapan enteras: ninguna queda asomando a medias junto al letrero.
        let paso = lado / 8
        func lugares(_ pegado: CGFloat, _ enRaya: CGFloat, _ marco: (CGFloat) -> CGRect) -> [CGRect] {
            abs(enRaya - pegado) > 0.5 ? [marco(pegado), marco(enRaya)] : [marco(pegado)]
        }
        let arriba = (caja.minY - separa).rounded(), abajo = (caja.maxY + separa).rounded()
        let aLaIzquierda = (caja.minX - separa).rounded(), aLaDerecha = (caja.maxX + separa).rounded()
        let encima = lugares(arriba, (arriba / paso).rounded(.down) * paso) { CGRect(x: x, y: $0 - h, width: w, height: h) }
        let debajo = lugares(abajo, (abajo / paso).rounded(.up) * paso) { CGRect(x: x, y: $0, width: w, height: h) }
        let derecha = lugares(aLaDerecha, (aLaDerecha / paso).rounded(.up) * paso) { CGRect(x: $0, y: y, width: w, height: h) }
        let izquierda = lugares(aLaIzquierda, (aLaIzquierda / paso).rounded(.down) * paso) { CGRect(x: $0 - w, y: y, width: w, height: h) }
        let orden: [CGRect]
        switch puesto.lado {
        case .encima: orden = encima + derecha + izquierda + debajo
        case .debajo: orden = debajo + derecha + izquierda + encima
        case .izquierda: orden = izquierda + encima + debajo + derecha
        case .derecha: orden = derecha + encima + debajo + izquierda
        }
        let tablero = CGRect(x: 0, y: 0, width: lado, height: lado).insetBy(dx: margen, dy: margen)
        func cruce(_ r: CGRect, _ zonas: [CGRect]) -> CGFloat {
            zonas.reduce(0) { suma, e in
                let c = r.intersection(e)
                return suma + (c.isNull ? 0 : c.width * c.height)
            }
        }
        func tapa(_ r: CGRect) -> CGFloat { cruce(r, evitar) + 0.2 * cruce(r, piezas) }
        // De los que caben, el que menos tapa; entre iguales, el primero del orden.
        let caben = orden.filter { tablero.contains($0) }.enumerated().map { (tapa: tapa($0.element), orden: $0.offset, marco: $0.element) }
        if let mejor = caben.min(by: { ($0.tapa, $0.orden) < ($1.tapa, $1.orden) }) { return mejor.marco }
        // Si no cabe en ningún lado, que solo pasa con un tablero muy chico, va al centro.
        return CGRect(x: dentro((lado - w) / 2, w), y: dentro((lado - h) / 2, h), width: w, height: h)
    }

    /// Coloca los globos. Cada uno tiene una docena de lugares posibles alrededor de su pieza; como son pocos globos,
    /// se prueban todas las combinaciones y se queda la que menos estorba. Devuelve un puesto por pedido, en su orden.
    /// - Parameters:
    ///   - pedidos: la casilla de cada globo y el ancho de su caja.
    ///   - ocupadas: las casillas con una pieza. Un globo prefiere no tapar ninguna.
    ///   - despejar: zonas que conviene dejar a la vista, como la insignia de la jugada.
    ///   - flechas: las jugadas dibujadas con una flecha. Un globo prefiere no quedar sobre el trazo de ninguna.
    static func colocar(_ pedidos: [(casilla: Casilla, ancho: CGFloat)], lado: CGFloat, abajo: Bando,
                        ocupadas: Set<Casilla> = [], despejar: [CGRect] = [], flechas: [Jugada] = []) -> [Puesto] {
        let anclas = Set(pedidos.map(\.casilla))
        let trazos = flechas.map { trazo($0, lado: lado, abajo: abajo) }
        // Los lugares de cada globo con lo que estorba cada uno por sí solo, del mejor al peor.
        let opciones: [[(puesto: Puesto, costo: CGFloat)]] = pedidos.map { pedido in
            let ancho = min(pedido.ancho.rounded(.up), lado - 2 * margen)
            let r = Tablero.rect(pedido.casilla, lado: lado, abajo: abajo)
            var lista: [(puesto: Puesto, costo: CGFloat)] = []
            for donde in Lado.allCases {
                for puesto in candidatos(donde, r: r, ancho: ancho, lado: lado) {
                    lista.append((puesto, costo(puesto, casilla: pedido.casilla, r: r, anclas: anclas, ocupadas: ocupadas,
                                                despejar: despejar, trazos: trazos, lado: lado, abajo: abajo)))
                }
            }
            // Un globo tan ancho que no cabe en ningún lado con su cola: centrado en lo que haya, encima o debajo.
            if lista.isEmpty { lista.append((forzado(r: r, ancho: ancho, lado: lado), 5000)) }
            // El orden es estable: entre dos lugares que estorban lo mismo, gana el que se probó primero.
            return lista.enumerated().sorted { ($0.element.costo, $0.offset) < ($1.element.costo, $1.offset) }.map(\.element)
        }

        var mejor: (puestos: [Puesto], costo: CGFloat)?
        func probar(_ elegidos: [Puesto], _ costo: CGFloat) {
            if let mejor, costo >= mejor.costo { return }
            guard elegidos.count < opciones.count else {
                mejor = (elegidos, costo)
                return
            }
            for opcion in opciones[elegidos.count] {
                let choques = elegidos.filter { seMontan(opcion.puesto, $0) }.count
                probar(elegidos + [opcion.puesto], costo + opcion.costo + 1000 * CGFloat(choques))
            }
        }
        probar([], 0)
        return mejor?.puestos ?? []
    }

    /// Los puntos del trazo de una flecha, uno cada pocos puntos: de donde sale, junto a su pieza, a donde llega.
    static func trazo(_ j: Jugada, lado: CGFloat, abajo: Bando) -> [CGPoint] {
        let a = Tablero.centro(j.desde, lado: lado, abajo: abajo), b = Tablero.centro(j.hasta, lado: lado, abajo: abajo)
        let largo = hypot(b.x - a.x, b.y - a.y), inicio = lado / 8 * 0.3
        guard largo > inicio else { return [b] }
        return stride(from: inicio, through: largo, by: 4).map { CGPoint(x: a.x + (b.x - a.x) * $0 / largo, y: a.y + (b.y - a.y) * $0 / largo) }
    }

    /// Si dos globos se tocan o quedan a menos de un margen.
    private static func seMontan(_ a: Puesto, _ b: Puesto) -> Bool {
        a.caja.insetBy(dx: -margen, dy: -margen).intersects(b.marco) || a.marco.intersects(b.caja.insetBy(dx: -margen, dy: -margen))
    }

    /// Cuánto entra la punta de la cola en la casilla de su pieza: por arriba toca la cabeza y por el costado, el cuerpo.
    private static func hundir(_ paso: CGFloat, _ donde: Lado) -> CGFloat {
        (paso * (donde == .encima || donde == .debajo ? 0.1 : 0.16)).rounded()
    }

    /// Los lugares posibles de un globo a un lado de su casilla, dentro del tablero.
    private static func candidatos(_ donde: Lado, r: CGRect, ancho: CGFloat, lado: CGFloat) -> [Puesto] {
        let hundir = hundir(r.width, donde)
        switch donde {
        case .encima, .debajo:
            let x = r.midX.rounded()
            let punta = CGPoint(x: x, y: donde == .encima ? r.minY + hundir : r.maxY - hundir)
            let y = donde == .encima ? punta.y - cola - alto : punta.y + cola
            guard y >= margen, y + alto <= lado - margen else { return [] }
            // Centrado sobre la pieza y, a cada lado, a medio camino y hasta donde la cola lo permite.
            let centrado = x - ancho / 2, tope = max(0, ancho / 2 - esquina)
            var lista: [Puesto] = []
            for corrimiento in [0, -0.5, 0.5, -1, 1] as [CGFloat] {
                let x0 = min(max(centrado + corrimiento * tope, margen), lado - margen - ancho).rounded()
                guard x >= x0 + esquina, x <= x0 + ancho - esquina else { continue }
                let puesto = Puesto(caja: CGRect(x: x0, y: y, width: ancho, height: alto), punta: punta)
                if !lista.contains(puesto) { lista.append(puesto) }
            }
            return lista
        case .izquierda, .derecha:
            let y = r.midY.rounded()
            let punta = CGPoint(x: donde == .izquierda ? r.minX + hundir : r.maxX - hundir, y: y)
            let x0 = donde == .izquierda ? punta.x - cola - ancho : punta.x + cola
            guard x0 >= margen, x0 + ancho <= lado - margen else { return [] }
            return [Puesto(caja: CGRect(x: x0, y: y - alto / 2, width: ancho, height: alto), punta: punta)]
        }
    }

    private static func forzado(r: CGRect, ancho: CGFloat, lado: CGFloat) -> Puesto {
        let hundir = hundir(r.width, .encima)
        let encima = r.minY + hundir - cola - alto >= margen
        let punta = CGPoint(x: r.midX.rounded(), y: encima ? r.minY + hundir : r.maxY - hundir)
        let x0 = min(max(punta.x - ancho / 2, margen), lado - margen - ancho).rounded()
        return Puesto(caja: CGRect(x: x0, y: encima ? punta.y - cola - alto : punta.y + cola, width: ancho, height: alto), punta: punta)
    }

    /// Qué tan mal queda un globo en un lugar, por sí solo. Lo peor es tapar otra pieza de la que se habla o la
    /// insignia; después, quedar sobre el trazo de una flecha; después, tapar cualquier pieza, que al costado se tapa
    /// entera y arriba o abajo solo un borde; y por último, no ir encima o ir descentrado. Montarse sobre otro globo
    /// se cobra aparte, y es lo más caro.
    private static func costo(_ p: Puesto, casilla: Casilla, r: CGRect, anclas: Set<Casilla>, ocupadas: Set<Casilla>,
                              despejar: [CGRect], trazos: [[CGPoint]], lado: CGFloat, abajo: Bando) -> CGFloat {
        let donde = p.lado
        let alCostado = donde == .izquierda || donde == .derecha
        var costo: CGFloat = donde == .encima ? 0 : (donde == .debajo ? 4 : 6)
        if !alCostado { costo += abs(p.caja.midX - r.midX.rounded()) / max(1, p.caja.width) * 3 }
        for zona in despejar where p.caja.intersects(zona) { costo += 60 }
        // El trazo de una flecha mide unos diez puntos de ancho: la caja se agranda la mitad para contarlo.
        let ancha = p.caja.insetBy(dx: -5, dy: -5)
        for trazo in trazos where trazo.contains(where: { ancha.contains($0) }) { costo += 30 }
        for i in 0..<64 where Casilla(i) != casilla {
            let c = Casilla(i)
            let tapa = p.caja.intersection(Tablero.rect(c, lado: lado, abajo: abajo))
            guard !tapa.isNull, tapa.width >= 2, tapa.height >= 2 else { continue }
            if anclas.contains(c) { costo += 80 } else if ocupadas.contains(c) { costo += alCostado ? 25 : 10 }
        }
        return costo
    }
}

/// Cómo se reparte la ventana: el tablero a la izquierda y el panel a la derecha, centrados.
struct Disposicion: Equatable {
    static let margen: CGFloat = 24
    static let anchoPanel: CGFloat = 252
    /// Con un tablero más chico que esto, el panel ya no cabe a su lado con los dos personajes y las jugadas a la vista,
    /// ni la tienda con sus dos filas.
    static let ladoMinimo: CGFloat = 560

    let tablero: CGRect
    let panel: CGRect

    init(_ tamano: CGSize) {
        let m = Self.margen
        let cabe = min(tamano.height - 2 * m, tamano.width - 3 * m - Self.anchoPanel)
        // El lado es múltiplo de 8: las casillas caen en puntos enteros y sus bordes se ven nítidos.
        let lado = max(Self.ladoMinimo, (cabe / 8).rounded(.down) * 8)
        let ancho = lado + m + Self.anchoPanel
        let x = max(m, ((tamano.width - ancho) / 2).rounded())
        let y = max(m, ((tamano.height - lado) / 2).rounded())
        tablero = CGRect(x: x, y: y, width: lado, height: lado)
        panel = CGRect(x: x + lado + m, y: y, width: Self.anchoPanel, height: lado)
    }

    /// El tamaño de ventana que deja el tablero de ese lado.
    static func tamano(lado: CGFloat) -> CGSize {
        CGSize(width: lado + 3 * margen + anchoPanel, height: lado + 2 * margen)
    }
}
