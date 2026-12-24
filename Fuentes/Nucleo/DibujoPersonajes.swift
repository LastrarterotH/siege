import CoreGraphics
import CoreText
import Foundation

/// `panda` no es una forma de cara para elegir: es la cabeza de peluche de Maestro Paltosky.
enum Rostro: String, CaseIterable, Codable { case nino, ovalado, cuadrado, alargado, panda }
enum Peinado: String, CaseIterable, Codable { case corto, flequillo, largo, coletas, rizado, puntas, pico, mono, trenza, mechones, calvo }
enum Nariz: String, CaseIterable, Codable { case chica, recta, redonda, aguilena }
enum Ropa: String, CaseIterable, Codable { case polera, paje, bufon, armadura, habito, vestido, manto, traje, chaleco }
enum Sombrero: String, CaseIterable, Codable { case ninguno, gorra, palta, mago, corona, tiara, coronaReal, bufon, casco, mitra, almena, olla }
enum Lentes: String, CaseIterable, Codable { case ninguno, redondos, deSol, monoculo }
enum Vello: String, CaseIterable, Codable { case ninguno, bigote, manubrio, barba }
/// Señas de la cara: lo que distingue a un personaje de otro.
enum Rasgo: String, CaseIterable, Codable { case pecas, lunar, rombo, arrugas, cicatriz }

extension Sombrero {
    /// Los sombreros que tapan la cabeza: con ellos el pelo solo se ve por debajo del borde.
    var cubre: Bool {
        switch self {
        case .ninguno, .corona, .tiara: return false
        case .gorra, .palta, .mago, .coronaReal, .bufon, .casco, .mitra, .almena, .olla: return true
        }
    }
}

/// Un personaje: el de quien juega o un rival. Es una lista de rasgos; la cara de cada momento la pone el `Gesto`.
struct Personaje: Equatable, Codable {
    var rostro: Rostro = .nino
    var piel: UInt32 = 0xF3BE95
    var ojos: UInt32 = 0x5A3A22
    var peinado: Peinado = .corto
    var pelo: UInt32 = 0x6A4428
    var nariz: Nariz = .chica
    var ropa: Ropa = .polera
    var colorRopa: UInt32 = 0x3F7BF6
    var sombrero: Sombrero = .ninguno
    var colorSombrero: UInt32 = 0xE5281F
    var lentes: Lentes = .ninguno
    var vello: Vello = .ninguno
    /// Capa, del color dado. Con `cuelloAlto` es la de un villano.
    var capa: UInt32?
    var cuelloAlto = false
    var pestanas = false
    /// Aros de oro en las orejas.
    var aros = false
    /// Cejas gruesas y caídas hacia el centro: cara de pocos amigos aunque esté tranquilo.
    var cejasBravas = false
    var rasgos: [Rasgo] = []
}

// MARK: Formas

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func circulo(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil)
}

private func elipse(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry), transform: nil)
}

private func caja(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat, _ radio: CGFloat) -> CGPath {
    let r = min(radio, ancho / 2, alto / 2)
    return CGPath(roundedRect: CGRect(x: x, y: y, width: ancho, height: alto), cornerWidth: r, cornerHeight: r, transform: nil)
}

private func poligono(_ puntos: [(CGFloat, CGFloat)]) -> CGPath {
    let p = CGMutablePath()
    for (i, punto) in puntos.enumerated() {
        if i == 0 { p.move(to: pt(punto.0, punto.1)) } else { p.addLine(to: pt(punto.0, punto.1)) }
    }
    p.closeSubpath()
    return p
}

private func trazado(_ dibujar: (CGMutablePath) -> Void) -> CGPath {
    let p = CGMutablePath()
    dibujar(p)
    return p
}

/// La misma forma al otro lado de la cara.
private func espejo(_ path: CGPath) -> CGPath {
    var t = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 100, ty: 0)
    return path.copy(using: &t) ?? path
}

private func corrido(_ path: CGPath, _ dx: CGFloat, _ dy: CGFloat) -> CGPath {
    var t = CGAffineTransform(translationX: dx, y: dy)
    return path.copy(using: &t) ?? path
}

private func junto(_ partes: [CGPath]) -> CGPath {
    let p = CGMutablePath()
    for q in partes { p.addPath(q) }
    return p
}

private func estrella(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, puntas: Int = 4, hondo: CGFloat = 0.42) -> CGPath {
    var puntos: [(CGFloat, CGFloat)] = []
    for i in 0..<(puntas * 2) {
        let radio = i % 2 == 0 ? r : r * hondo
        let a = CGFloat(i) * .pi / CGFloat(puntas) - .pi / 2
        puntos.append((x + cos(a) * radio, y + sin(a) * radio))
    }
    return poligono(puntos)
}

private func gota(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) -> CGPath {
    trazado { p in
        p.move(to: pt(x, y - 6 * k))
        p.addCurve(to: pt(x + 3.6 * k, y + 1.5 * k), control1: pt(x + 1 * k, y - 3 * k), control2: pt(x + 3.6 * k, y - 1 * k))
        p.addCurve(to: pt(x - 3.6 * k, y + 1.5 * k), control1: pt(x + 3.6 * k, y + 6.3 * k), control2: pt(x - 3.6 * k, y + 6.3 * k))
        p.addCurve(to: pt(x, y - 6 * k), control1: pt(x - 3.6 * k, y - 1 * k), control2: pt(x - 1 * k, y - 3 * k))
        p.closeSubpath()
    }
}

// MARK: El pincel

/// Lo que hace falta para pintar con un mismo oficio todas las partes: relleno, sombra de un lado y contorno de tinta.
private struct Lienzo {
    let ctx: CGContext
    /// El trazo más fino que se dibuja, en unidades del dibujo: lo que mide un píxel de pantalla. En un retrato chico,
    /// o en un monitor que no es Retina, un trazo más fino que eso sale gris y borroso.
    var minimo: CGFloat = 0
    static let contorno: CGFloat = 2.4
    static let fino: CGFloat = 1.6

    func rellenar(_ p: CGPath, _ c: CGColor) {
        ctx.addPath(p); ctx.setFillColor(c); ctx.fillPath()
    }

    func trazar(_ p: CGPath, _ ancho: CGFloat = Lienzo.fino, _ c: CGColor = DibujoMarca.tinta) {
        ctx.addPath(p); ctx.setStrokeColor(c); ctx.setLineWidth(max(ancho, minimo)); ctx.strokePath()
    }

    func dentro(_ recorte: CGPath, _ cuerpo: () -> Void) {
        ctx.saveGState()
        ctx.addPath(recorte); ctx.clip()
        cuerpo()
        ctx.restoreGState()
    }

    /// Una media luna de sombra hacia abajo y a la derecha: la luz viene de arriba a la izquierda.
    func sombrear(_ p: CGPath, alfa: CGFloat = 0.14, dx: CGFloat = -3.2, dy: CGFloat = -2.6) {
        ctx.saveGState()
        ctx.addPath(p); ctx.clip()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.setFillColor(CGColor(gray: 0, alpha: alfa))
        ctx.fill(p.boundingBoxOfPath.insetBy(dx: -6, dy: -6))
        ctx.setBlendMode(.destinationOut)
        ctx.translateBy(x: dx, y: dy)
        ctx.addPath(p); ctx.setFillColor(CGColor(gray: 0, alpha: 1)); ctx.fillPath()
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    func forma(_ p: CGPath, _ c: CGColor, borde: CGFloat = Lienzo.contorno, sombra: CGFloat = 0.14) {
        rellenar(p, c)
        if sombra > 0 { sombrear(p, alfa: sombra) }
        if borde > 0 { trazar(p, borde) }
    }

    /// Varias formas que se funden en una sola silueta, sin costuras entre ellas.
    func silueta(_ partes: [CGPath], _ c: CGColor, sombra: CGFloat = 0.14) {
        for q in partes { trazar(q, Lienzo.contorno * 2) }
        for q in partes { rellenar(q, c) }
        if sombra > 0 { for q in partes { sombrear(q, alfa: sombra * 0.8) } }
    }

    func brillo(_ p: CGPath, ancho: CGFloat = 2.2, alfa: CGFloat = 0.42) {
        trazar(p, ancho, CGColor(gray: 1, alpha: alfa))
    }
}

/// Los personajes, dibujados por código en una caja de 100 × 100 con el origen arriba a la izquierda,
/// con el mismo trazo de tinta que las piezas. Solo usa CoreGraphics y CoreText.
enum DibujoPersonajes {
    static let tinta = DibujoMarca.tinta
    /// Por debajo de estos píxeles de pantalla por unidad, el personaje se dibuja en simple.
    static let unidadSimple: CGFloat = 0.72

    static func color(_ hex: UInt32, alfa: CGFloat = 1) -> CGColor {
        CGColor(colorSpace: DibujoMarca.espacio,
                components: [CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, alfa])!
    }

    /// El mismo color más oscuro (`f` menor que 1) o más claro (mayor que 1, hacia el blanco).
    static func tono(_ hex: UInt32, _ f: CGFloat) -> UInt32 {
        func canal(_ v: UInt32) -> UInt32 {
            let x = CGFloat(v)
            let y = f <= 1 ? x * f : x + (255 - x) * (f - 1)
            return UInt32(max(0, min(255, y.rounded())))
        }
        return (canal((hex >> 16) & 0xFF) << 16) | (canal((hex >> 8) & 0xFF) << 8) | canal(hex & 0xFF)
    }

    private static func luz(_ hex: UInt32) -> CGFloat {
        (0.299 * CGFloat((hex >> 16) & 0xFF) + 0.587 * CGFloat((hex >> 8) & 0xFF) + 0.114 * CGFloat(hex & 0xFF)) / 255
    }

    // MARK: La cabeza

    private struct Medidas {
        let w: CGFloat, menton: CGFloat, c1: CGPoint, c2: CGPoint, ojos: CGFloat, boca: CGFloat, nariz: CGFloat
    }

    private static func medidas(_ r: Rostro) -> Medidas {
        switch r {
        // Redonda y corta, ovalada y más angosta, de mandíbula ancha, y larga: que se distingan también en chico.
        case .nino: return Medidas(w: 26.5, menton: 69.5, c1: pt(77, 61), c2: pt(67, 70.5), ojos: 47.5, boca: 60.5, nariz: 54.5)
        case .ovalado: return Medidas(w: 24.5, menton: 73, c1: pt(74, 61), c2: pt(62, 73.5), ojos: 46.5, boca: 62.5, nariz: 54.5)
        case .cuadrado: return Medidas(w: 26, menton: 72, c1: pt(76.5, 68.5), c2: pt(70.5, 73), ojos: 46.5, boca: 62, nariz: 54.5)
        case .alargado: return Medidas(w: 23.5, menton: 76, c1: pt(73.5, 61), c2: pt(60, 77), ojos: 46, boca: 64.5, nariz: 55)
        // Ancha y redonda, con los ojos más abajo: una cabeza de peluche.
        case .panda: return Medidas(w: 28, menton: 72, c1: pt(78.5, 62), c2: pt(68, 72.5), ojos: 48.5, boca: 63, nariz: 57)
        }
    }

    private static func cabeza(_ m: Medidas) -> CGPath {
        trazado { q in
            q.move(to: pt(50, 19))
            q.addCurve(to: pt(50 + m.w, 44), control1: pt(50 + m.w * 0.62, 19), control2: pt(50 + m.w, 29))
            q.addCurve(to: pt(50, m.menton), control1: m.c1, control2: m.c2)
            q.addCurve(to: pt(50 - m.w, 44), control1: pt(100 - m.c2.x, m.c2.y), control2: pt(100 - m.c1.x, m.c1.y))
            q.addCurve(to: pt(50, 19), control1: pt(50 - m.w, 29), control2: pt(50 - m.w * 0.62, 19))
            q.closeSubpath()
        }
    }

    /// El casquete de pelo que asoma alrededor del cráneo. Abierto: solo el arco de sien a sien.
    private static func casquete(_ m: Medidas, hasta y: CGFloat = 46, alto: CGFloat = 12.5, holgura: CGFloat = 2.6) -> CGPath {
        trazado { q in
            q.move(to: pt(50 - m.w - holgura, y))
            q.addCurve(to: pt(50, alto), control1: pt(50 - m.w - holgura - 1.5, 25), control2: pt(50 - m.w * 0.7, alto))
            q.addCurve(to: pt(50 + m.w + holgura, y), control1: pt(50 + m.w * 0.7, alto), control2: pt(50 + m.w + holgura + 1.5, 25))
            q.closeSubpath()
        }
    }

    /// La línea del pelo sobre la frente, de la sien derecha a la izquierda.
    private static func lineaDePelo(_ peinado: Peinado, _ m: Medidas) -> CGPath? {
        let d = 50 + m.w + 0.5, i = 50 - m.w - 0.5
        switch peinado {
        case .corto:
            return trazado { q in
                q.move(to: pt(d, 45))
                q.addCurve(to: pt(66, 31), control1: pt(d - 1, 38), control2: pt(72, 33))
                q.addCurve(to: pt(40, 28), control1: pt(58, 28), control2: pt(48, 31.5))
                q.addCurve(to: pt(31, 33.5), control1: pt(36, 26.5), control2: pt(32, 29))
                q.addCurve(to: pt(i, 45), control1: pt(27.5, 35.5), control2: pt(i + 1, 40))
            }
        case .flequillo, .coletas:
            return trazado { q in
                q.move(to: pt(d, 51))
                q.addCurve(to: pt(d - 3.5, 34.5), control1: pt(d, 45), control2: pt(d - 2, 38))
                q.addQuadCurve(to: pt(61, 34.5), control: pt(67.5, 38.2))
                q.addQuadCurve(to: pt(47, 34.5), control: pt(54, 38.4))
                q.addQuadCurve(to: pt(34, 34.5), control: pt(40.5, 38.2))
                q.addQuadCurve(to: pt(i + 3.5, 34.5), control: pt(30.5, 37.8))
                q.addCurve(to: pt(i, 51), control1: pt(i + 2, 38), control2: pt(i, 45))
            }
        case .largo:
            return trazado { q in
                q.move(to: pt(d, 58))
                q.addCurve(to: pt(50, 24.5), control1: pt(d, 39), control2: pt(64, 27))
                q.addCurve(to: pt(i, 58), control1: pt(36, 27), control2: pt(i, 39))
            }
        case .rizado:
            return trazado { q in
                q.move(to: pt(d, 44))
                q.addLine(to: pt(d - 2.5, 31))
                var antes = d - 2.5
                for x in [62, 50, 38, i + 2.5] as [CGFloat] {
                    q.addQuadCurve(to: pt(x, 31), control: pt((antes + x) / 2, 38.5))
                    antes = x
                }
                q.addLine(to: pt(i, 44))
            }
        case .puntas:
            return trazado { q in
                q.move(to: pt(d, 45))
                for punto in [(72, 30), (66, 36.5), (59, 28), (52, 36.5), (45, 28), (38, 36.5), (31, 29.5)] as [(CGFloat, CGFloat)] {
                    q.addLine(to: pt(punto.0, punto.1))
                }
                q.addLine(to: pt(i, 45))
            }
        case .pico:
            return trazado { q in
                q.move(to: pt(d, 44))
                q.addCurve(to: pt(66, 27.5), control1: pt(d - 0.5, 36), control2: pt(72, 29.5))
                q.addQuadCurve(to: pt(55, 30.5), control: pt(60, 27))
                q.addLine(to: pt(50, 37.5))
                q.addLine(to: pt(45, 30.5))
                q.addQuadCurve(to: pt(34, 27.5), control: pt(40, 27))
                q.addCurve(to: pt(i, 44), control1: pt(28, 29.5), control2: pt(i + 0.5, 36))
            }
        case .mono, .trenza:
            return trazado { q in
                q.move(to: pt(d, 46))
                q.addCurve(to: pt(62, 28.5), control1: pt(d - 1, 37), control2: pt(70, 30.5))
                q.addQuadCurve(to: pt(50, 31.5), control: pt(55, 27.5))
                q.addQuadCurve(to: pt(38, 28.5), control: pt(45, 27.5))
                q.addCurve(to: pt(i, 46), control1: pt(30, 30.5), control2: pt(i + 1, 37))
            }
        case .mechones, .calvo:
            return nil
        }
    }

    /// La zona de pelo que encierra una línea de pelo: todo lo que queda por encima de ella.
    private static func zona(sobre linea: CGPath) -> CGPath {
        let q = CGMutablePath()
        q.addPath(linea)
        let fin = linea.currentPoint, caja = linea.boundingBoxOfPath
        q.addLine(to: pt(4, fin.y)); q.addLine(to: pt(4, -6)); q.addLine(to: pt(96, -6)); q.addLine(to: pt(96, caja.maxY))
        q.closeSubpath()
        return q
    }

    // MARK: La cara de cada gesto

    private enum Ojos { case abiertos, grandes, arco, medio }
    private enum Boca { case sonrisa, abierta, muyAbierta, ladeada, ondulada, o, triste, grunido, mueca }

    private struct Cara {
        var ojos: Ojos = .abiertos
        var mirada = CGPoint.zero
        /// Altura de cada ceja y cuánto sube su punta interior (negativo: baja, cara de enojo).
        var cejaIzq: (alto: CGFloat, sube: CGFloat) = (0, 0)
        var cejaDer: (alto: CGFloat, sube: CGFloat) = (0, 0)
        var boca: Boca = .sonrisa
        var rubor: CGFloat = 0.3
    }

    private static func cara(_ gesto: Gesto) -> Cara {
        var c = Cara()
        switch gesto {
        case .tranquilo: break
        case .pensando:
            c.mirada = pt(1.8, -2); c.cejaIzq = (-3, 0.6); c.cejaDer = (0, -0.8); c.boca = .ladeada; c.rubor = 0.2
        case .contento:
            c.ojos = .arco; c.cejaIzq = (-2, 0.5); c.cejaDer = (-2, 0.5); c.boca = .abierta; c.rubor = 0.5
        case .preocupado:
            c.mirada = pt(0, 1); c.cejaIzq = (-0.5, 3.2); c.cejaDer = (-0.5, 3.2); c.boca = .ondulada; c.rubor = 0.12
        case .asustado:
            c.ojos = .grandes; c.cejaIzq = (-5, 2.4); c.cejaDer = (-5, 2.4); c.boca = .o; c.rubor = 0
        case .triste:
            c.ojos = .medio; c.mirada = pt(0, 1.6); c.cejaIzq = (0, 3.6); c.cejaDer = (0, 3.6); c.boca = .triste; c.rubor = 0.12
        case .festejando:
            c.ojos = .arco; c.cejaIzq = (-3, 0.8); c.cejaDer = (-3, 0.8); c.boca = .muyAbierta; c.rubor = 0.55
        case .enojado:
            c.cejaIzq = (2, -3.8); c.cejaDer = (2, -3.8); c.boca = .grunido; c.rubor = 0
        case .confiado:
            c.ojos = .medio; c.mirada = pt(1.3, 0.4); c.cejaIzq = (1, -1.2); c.cejaDer = (-3, 0.4); c.boca = .mueca; c.rubor = 0.2
        }
        return c
    }

    // MARK: Dibujar

    /// La boca de un gesto, centrada en x 50 y a la altura `by`. `trazo` es el color de la línea.
    private static func dibujarBoca(_ boca: Boca, en l: Lienzo, by: CGFloat, trazo: CGColor) {
        let contorno = Lienzo.contorno, blanco = DibujoMarca.blanco
        let lengua = color(0xFF6B81), fondoBoca = color(0x5B1620)
        switch boca {
        case .sonrisa:
            l.trazar(trazado { q in q.move(to: pt(43, by - 2.5)); q.addQuadCurve(to: pt(57, by - 2.5), control: pt(50, by + 5.2)) }, contorno, trazo)
        case .abierta, .muyAbierta:
            let a: CGFloat = boca == .muyAbierta ? 10.5 : 8.2, h: CGFloat = boca == .muyAbierta ? 11.5 : 8.4
            let hueco = trazado { q in
                q.move(to: pt(50 - a, by - 4)); q.addLine(to: pt(50 + a, by - 4))
                q.addCurve(to: pt(50 - a, by - 4), control1: pt(50 + a, by - 4 + h * 1.35), control2: pt(50 - a, by - 4 + h * 1.35))
                q.closeSubpath()
            }
            l.rellenar(hueco, fondoBoca)
            l.dentro(hueco) {
                l.rellenar(elipse(50, by - 4 + h, a * 0.62, h * 0.42), lengua)
                l.rellenar(CGPath(rect: CGRect(x: 50 - a, y: by - 4, width: a * 2, height: 2.7), transform: nil), blanco)
            }
            l.trazar(hueco, contorno)
        case .ladeada:
            l.trazar(trazado { q in q.move(to: pt(46.5, by + 0.8)); q.addQuadCurve(to: pt(57, by - 1.8), control: pt(52, by + 1.6)) }, contorno, trazo)
        case .ondulada:
            l.trazar(trazado { q in
                q.move(to: pt(42.5, by)); q.addCurve(to: pt(57.5, by), control1: pt(47, by - 4.6), control2: pt(53, by + 4.6))
            }, contorno, trazo)
        case .o:
            l.forma(elipse(50, by + 0.5, 3.9, 5.2), fondoBoca, sombra: 0)
        case .triste:
            l.trazar(trazado { q in q.move(to: pt(43.5, by + 2)); q.addQuadCurve(to: pt(56.5, by + 2), control: pt(50, by - 5)) }, contorno, trazo)
        case .grunido:
            let dientes = caja(42.5, by - 3.8, 15, 7.4, 3)
            l.forma(dientes, blanco, sombra: 0)
            l.trazar(trazado { q in
                for x in [46.5, 50, 53.5] as [CGFloat] { q.move(to: pt(x, by - 3.8)); q.addLine(to: pt(x, by + 3.6)) }
            }, 1.4)
        case .mueca:
            l.trazar(trazado { q in q.move(to: pt(44, by)); q.addQuadCurve(to: pt(57.5, by - 4), control: pt(53, by + 3.2)) }, contorno, trazo)
        }
    }

    /// La cara de un panda de peluche: parches oscuros con ojos de botón, nariz chica y boca de gato. En reposo no
    /// tiene cejas, como el peluche: aparecen cuando el gesto las mueve.
    private static func caraDePanda(_ p: Personaje, _ c: Cara, _ m: Medidas, en l: Lienzo, ox: CGFloat, parpadeo: Bool, simple: Bool) {
        let oy = m.ojos, ny = m.nariz, by = m.boca
        let carbon = color(0x33333C), claro = color(0xF4F0E6), blanco = DibujoMarca.blanco
        if c.rubor > 0 {
            for s in [-1, 1] as [CGFloat] { l.rellenar(elipse(50 + s * 19, oy + 13, 4.4, 2.9), color(0xFF5E8E, alfa: c.rubor)) }
        }
        for lado in [0, 1] {
            let s: CGFloat = lado == 0 ? -1 : 1
            let x = 50 + s * ox
            // El parche: un óvalo que cae hacia afuera.
            var giro = CGAffineTransform(translationX: x, y: oy + 0.8).rotated(by: -s * 0.3)
            let parche = CGPath(ellipseIn: CGRect(x: -9, y: -10.2, width: 18, height: 20.4), transform: &giro)
            l.rellenar(parche, carbon)
            l.trazar(parche, Lienzo.fino)

            let cerrado = parpadeo && c.ojos != .arco
            if cerrado {
                l.trazar(trazado { q in q.move(to: pt(x - 5.2, oy + 0.4)); q.addQuadCurve(to: pt(x + 5.2, oy + 0.4), control: pt(x, oy + 4.2)) }, 2.4, claro)
            } else if c.ojos == .arco {
                l.trazar(trazado { q in q.move(to: pt(x - 5.4, oy + 2.2)); q.addQuadCurve(to: pt(x + 5.4, oy + 2.2), control: pt(x, oy - 6)) }, 2.8, claro)
            } else {
                // El ojo de botón: un disco de color con la pupila grande y dos brillos.
                let grande = c.ojos == .grandes, medio = c.ojos == .medio
                let r: CGFloat = grande ? 7.3 : 6.5
                let ojo = circulo(x, oy, r)
                l.rellenar(ojo, color(p.ojos))
                l.dentro(ojo) {
                    if !simple { l.trazar(circulo(x, oy, r - 0.6), 1.5, color(tono(p.ojos, 0.7))) }
                    let px = x + c.mirada.x * 0.9, py = oy + c.mirada.y * 0.9 + (medio ? 1.4 : 0)
                    l.rellenar(circulo(px, py, grande ? 3.1 : 3.8), tinta)
                    if !simple {
                        l.rellenar(circulo(px - 1.6, py - 1.8, 1.5), blanco)
                        l.rellenar(circulo(px + 1.8, py + 1.7, 0.75), blanco)
                    }
                    if medio { l.rellenar(CGPath(rect: CGRect(x: x - 9, y: oy - 10, width: 18, height: 9.2), transform: nil), carbon) }
                }
                // El párpado a medio cerrar se marca con una línea clara: sobre el parche, una de tinta no se vería.
                if medio { l.trazar(trazado { q in q.move(to: pt(x - r + 0.4, oy - 0.8)); q.addLine(to: pt(x + r - 0.4, oy - 0.8)) }, 1.9, color(0x9C9CA8)) }
            }

            // La ceja, solo si el gesto la mueve. Va sobre el pelo claro, entre el parche y la capucha.
            let forma = lado == 0 ? c.cejaIzq : c.cejaDer
            if forma.alto != 0 || forma.sube != 0 {
                let base = max(34.6, oy - 13.2 + forma.alto * 0.45)
                let adentro = pt(x - s * 5, base - forma.sube * 0.85)
                let afuera = pt(x + s * 5.8, base + forma.sube * 0.5)
                let medio = pt(x, (adentro.y + afuera.y) / 2 - 1.2)
                l.trazar(trazado { q in q.move(to: afuera); q.addQuadCurve(to: adentro, control: medio) }, 2.6)
            }
        }

        // La nariz: un triángulo redondeado, con su brillo.
        let nariz = trazado { q in
            q.move(to: pt(46.2, ny - 1.8))
            q.addQuadCurve(to: pt(53.8, ny - 1.8), control: pt(50, ny - 3.8))
            q.addQuadCurve(to: pt(50, ny + 3), control: pt(53.8, ny + 2))
            q.addQuadCurve(to: pt(46.2, ny - 1.8), control: pt(46.2, ny + 2))
            q.closeSubpath()
        }
        l.rellenar(nariz, tinta)
        l.trazar(nariz, 1)
        if !simple { l.rellenar(elipse(48.9, ny - 1.5, 1.3, 0.6), CGColor(gray: 1, alpha: 0.7)) }

        // La boca: en reposo, la de gato del peluche; en los demás gestos, la de siempre, algo más chica.
        if c.boca == .sonrisa {
            l.trazar(trazado { q in q.move(to: pt(50, ny + 3)); q.addLine(to: pt(50, by - 1.6)) }, 1.9)
            let media = trazado { q in q.move(to: pt(50, by - 1.6)); q.addQuadCurve(to: pt(43.8, by - 2.4), control: pt(47, by + 3)) }
            for q in [media, espejo(media)] { l.trazar(q, 2.2) }
        } else {
            l.ctx.saveGState()
            l.ctx.translateBy(x: 50, y: by + 1); l.ctx.scaleBy(x: 0.8, y: 0.8); l.ctx.translateBy(x: -50, y: -(by + 1))
            // Enojado no muestra los dientes: en un peluche, basta la boca hacia abajo y las cejas.
            dibujarBoca(c.boca == .grunido ? .triste : c.boca, en: l, by: by + 1, trazo: tinta)
            l.ctx.restoreGState()
        }
    }

    /// Dibuja el personaje. `parpadeo` cierra los ojos un instante: es lo que le da vida cuando no pasa nada.
    static func dibujar(_ p: Personaje, gesto: Gesto, parpadeo: Bool = false, en ctx: CGContext, caja destino: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: destino.minX, y: destino.minY)
        ctx.scaleBy(x: destino.width / 100, y: destino.height / 100)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        // Cuántos píxeles de pantalla mide una unidad del dibujo. Cuando son pocos (un retrato chico, o un monitor que
        // no es Retina) se dibuja en simple: sin trazos más finos que un píxel y sin los detalles que se vuelven mancha.
        let matriz = ctx.ctm
        let unidad = (matriz.a * matriz.a + matriz.b * matriz.b).squareRoot()
        let simple = unidad > 0 && unidad < DibujoPersonajes.unidadSimple
        let l = Lienzo(ctx: ctx, minimo: unidad > 0 ? min(3, 0.95 / unidad) : 0)
        let contorno = Lienzo.contorno, fino = Lienzo.fino

        let m = medidas(p.rostro)
        let craneo = cabeza(m)
        let piel = color(p.piel), pielSombra = color(tono(p.piel, 0.74))
        let pelo = color(p.pelo)
        let ropa = color(p.colorRopa), ropaOscura = color(tono(p.colorRopa, 0.72)), ropaClara = color(tono(p.colorRopa, 1.3))
        let blanco = DibujoMarca.blanco
        let oro = color(0xFFC43D), oroOscuro = color(0xE0A21E)
        let acero = color(0xC9CCD6), aceroOscuro = color(0x9EA2B0)
        let rojo = color(0xE5281F)
        let c = cara(gesto)
        let cubre = p.sombrero.cubre
        let panda = p.rostro == .panda
        let borde: CGFloat = 33
        let bajoElBorde = CGPath(rect: CGRect(x: -10, y: borde, width: 120, height: 120), transform: nil)

        // 1. Lo que va detrás de todo: la capa y lo que cuelga del sombrero.
        if let capa = p.capa {
            if p.cuelloAlto {
                let ala = poligono([(35, 84), (10, 35), (2, 72), (6, 108), (35, 108)])
                let forro = poligono([(34, 84), (12.5, 43), (7.5, 73), (11, 108), (34, 108)])
                for q in [ala, espejo(ala)] { l.forma(q, color(0x26262E), sombra: 0) }
                for q in [forro, espejo(forro)] { l.forma(q, color(capa), borde: 0, sombra: 0.16) }
            } else {
                l.forma(trazado { q in
                    q.move(to: pt(3, 108))
                    q.addCurve(to: pt(30, 78), control1: pt(3, 91), control2: pt(13, 79))
                    q.addLine(to: pt(70, 78))
                    q.addCurve(to: pt(97, 108), control1: pt(87, 79), control2: pt(97, 91))
                    q.closeSubpath()
                }, color(capa))
            }
        }
        if p.sombrero == .mitra {
            let cinta = caja(31, 30, 7.5, 52, 2)
            for q in [cinta, espejo(cinta)] { l.forma(q, color(p.colorSombrero)) }
        }
        if panda {
            // Las orejas del panda asoman por arriba de lo que lleve en la cabeza.
            for s in [-1, 1] as [CGFloat] {
                l.forma(circulo(50 + s * 25.5, 17.5, 9.6), color(0x3A3A44))
                l.rellenar(circulo(50 + s * 25.5, 18.4, 4.6), color(0x5E5E6A))
            }
        }
        if p.sombrero == .palta {
            // El tallo, salvo en el panda: ahí van sus orejas.
            if !panda { l.forma(caja(47.4, 4, 5.2, 9, 2.2), color(0x6A4428)) }
            l.forma(elipse(50, 43, 33.5, 33), color(0x4E8B3A))
        }

        // 2. El pelo de atrás.
        var atras: [CGPath] = []
        switch p.peinado {
        case .corto, .mono, .trenza:
            if !cubre { atras = [casquete(m)] }
        case .pico:
            if !cubre { atras = [casquete(m, hasta: 44, alto: 14.5, holgura: 1.4)] }
        case .flequillo, .coletas:
            atras = [casquete(m, hasta: 53, alto: 12.5, holgura: 2.8)]
        case .largo:
            atras = [trazado { q in
                q.move(to: pt(50, 12.5))
                q.addCurve(to: pt(80.5, 44), control1: pt(69, 12.5), control2: pt(80.5, 26))
                q.addCurve(to: pt(83.5, 84), control1: pt(80.5, 60), control2: pt(85.5, 72))
                q.addQuadCurve(to: pt(70, 89), control: pt(78, 90))
                q.addLine(to: pt(30, 89))
                q.addQuadCurve(to: pt(16.5, 84), control: pt(22, 90))
                q.addCurve(to: pt(19.5, 44), control1: pt(14.5, 72), control2: pt(19.5, 60))
                q.addCurve(to: pt(50, 12.5), control1: pt(19.5, 26), control2: pt(31, 12.5))
                q.closeSubpath()
            }]
        case .puntas:
            if !cubre {
                atras = [poligono([(23, 46), (18.5, 30), (27, 32), (24.5, 14), (35, 22), (37.5, 5.5), (47, 17), (54, 3.5), (60, 17),
                                   (70.5, 7.5), (70, 23), (81, 18), (76.5, 32), (81.5, 35), (77, 46)]), casquete(m)]
            }
        case .rizado:
            if cubre {
                atras = [circulo(20.5, 44, 8.2), circulo(79.5, 44, 8.2), circulo(22.5, 53.5, 6.2), circulo(77.5, 53.5, 6.2)]
            } else {
                for n in 0...8 {
                    let a = (-20 + CGFloat(n) * 27.5) * .pi / 180
                    atras.append(circulo(50 + 28.5 * cos(a), 36 - 24.5 * sin(a), 8.8))
                }
            }
        case .mechones:
            atras = [circulo(50 - m.w - 1.5, 42.5, 5.6), circulo(50 - m.w - 3, 48.5, 5), circulo(50 - m.w - 0.5, 53.5, 4.4),
                     circulo(50 + m.w + 1.5, 42.5, 5.6), circulo(50 + m.w + 3, 48.5, 5), circulo(50 + m.w + 0.5, 53.5, 4.4)]
        case .calvo:
            break
        }
        if p.peinado == .mono && !cubre {
            l.forma(circulo(50, 10.5, 8.6), pelo)
        }
        if p.peinado == .coletas {
            let cola = trazado { q in
                q.move(to: pt(23, 42))
                q.addCurve(to: pt(8.5, 62), control1: pt(13, 42), control2: pt(7.5, 52))
                q.addCurve(to: pt(15, 79), control1: pt(9.5, 70), control2: pt(11.5, 76.5))
                q.addCurve(to: pt(25, 56), control1: pt(20.5, 73), control2: pt(25, 65))
                q.closeSubpath()
            }
            for q in [cola, espejo(cola)] { l.forma(q, pelo) }
            for q in [caja(17, 42, 9, 5, 2.4), caja(74, 42, 9, 5, 2.4)] { l.forma(q, rojo, borde: fino, sombra: 0) }
        }
        if !atras.isEmpty {
            let pintar = { l.silueta(atras, pelo) }
            if cubre { l.dentro(bajoElBorde, pintar) } else { pintar() }
        }

        // 3. Cuello y cuerpo.
        // Un peluche no tiene cuello: la cabeza se apoya en la ropa.
        if !panda {
            let cuello = caja(43.2, 60, 13.6, 25, 5)
            l.forma(cuello, piel, sombra: 0)
            l.dentro(cuello) { l.rellenar(corrido(craneo, 0, 4.5), CGColor(gray: 0, alpha: 0.18)) }
            l.trazar(cuello, contorno)
        }

        let torso = trazado { q in
            q.move(to: pt(9, 108))
            q.addCurve(to: pt(35, 80), control1: pt(9, 91), control2: pt(20, 82.5))
            q.addLine(to: pt(65, 80))
            q.addCurve(to: pt(91, 108), control1: pt(80, 82.5), control2: pt(91, 91))
            q.closeSubpath()
        }
        func escote(_ medio: CGFloat, _ hondo: CGFloat) -> CGPath {
            trazado { q in q.move(to: pt(50 - medio, 80)); q.addQuadCurve(to: pt(50 + medio, 80), control: pt(50, 80 + hondo * 2)) }
        }
        switch p.ropa {
        case .polera:
            l.forma(torso, ropa)
            let boca = escote(10, 5.6)
            l.rellenar(boca, piel)
            l.trazar(escote(12.4, 8), 2.6, ropaOscura)
            l.trazar(boca, contorno)
        case .paje:
            l.forma(torso, ropa)
            let pico = poligono([(44, 80), (56, 80), (50, 93)])
            l.forma(pico, piel, sombra: 0)
            l.trazar(trazado { q in
                q.move(to: pt(46, 86)); q.addLine(to: pt(54, 89)); q.move(to: pt(54, 86)); q.addLine(to: pt(46, 89))
            }, fino, color(0x6A4428))
            let parche = caja(59.5, 86.5, 9.5, 8.5, 2)
            l.forma(parche, ropaClara, borde: fino, sombra: 0)
            l.trazar(trazado { q in
                for x in [62, 64.3, 66.6] as [CGFloat] { q.move(to: pt(x, 85.4)); q.addLine(to: pt(x, 87.7)) }
            }, 1.1)
        case .bufon:
            l.rellenar(torso, ropa)
            l.dentro(torso) { l.rellenar(CGPath(rect: CGRect(x: 50, y: 70, width: 60, height: 50), transform: nil), oro) }
            l.sombrear(torso)
            l.trazar(torso, contorno)
            l.trazar(trazado { q in q.move(to: pt(50, 88)); q.addLine(to: pt(50, 108)) }, fino)
            let gola = poligono([(30.5, 80), (35.5, 92), (41, 83), (45.5, 94.5), (50, 84.5), (54.5, 94.5), (59, 83), (64.5, 92), (69.5, 80), (61, 77.5), (50, 80), (39, 77.5)])
            l.forma(gola, blanco)
            for b in [(35.5, 93), (45.5, 95.5), (54.5, 95.5), (64.5, 93)] as [(CGFloat, CGFloat)] {
                l.forma(circulo(b.0, b.1, 2.2), oro, borde: fino, sombra: 0)
            }
        case .armadura:
            l.forma(torso, acero)
            for q in [elipse(18, 94, 14.5, 10), elipse(82, 94, 14.5, 10)] { l.forma(q, aceroOscuro) }
            for q in [circulo(12, 93, 1.2), circulo(88, 93, 1.2)] { l.rellenar(q, tinta) }
            let gola = trazado { q in
                q.move(to: pt(37, 77.5)); q.addLine(to: pt(63, 77.5))
                q.addQuadCurve(to: pt(67, 88), control: pt(66.5, 82))
                q.addQuadCurve(to: pt(33, 88), control: pt(50, 97))
                q.addQuadCurve(to: pt(37, 77.5), control: pt(33.5, 82))
                q.closeSubpath()
            }
            l.forma(gola, color(0xE2E4EA))
            l.trazar(trazado { q in q.move(to: pt(36, 84.5)); q.addQuadCurve(to: pt(64, 84.5), control: pt(50, 91)) }, 2, ropa)
            l.brillo(trazado { q in q.move(to: pt(22, 99)); q.addQuadCurve(to: pt(30, 91), control: pt(24, 93)) })
        case .habito:
            l.forma(torso, ropa)
            let cogulla = trazado { q in
                q.move(to: pt(32, 79))
                q.addCurve(to: pt(50, 97), control1: pt(32, 91), control2: pt(41, 97))
                q.addCurve(to: pt(68, 79), control1: pt(59, 97), control2: pt(68, 91))
                q.addLine(to: pt(60.5, 78))
                q.addCurve(to: pt(50, 89), control1: pt(60.5, 85), control2: pt(56, 89))
                q.addCurve(to: pt(39.5, 78), control1: pt(44, 89), control2: pt(39.5, 85))
                q.closeSubpath()
            }
            l.forma(cogulla, ropaOscura)
            for q in [caja(48.6, 88.4, 2.8, 10, 0.8), caja(45.9, 91, 8.2, 2.7, 0.8)] { l.forma(q, oro, borde: 1.3, sombra: 0) }
        case .vestido:
            for q in [circulo(16, 96, 12), circulo(84, 96, 12)] { l.forma(q, ropaClara) }
            l.forma(torso, ropa)
            let boca = escote(15, 8)
            l.rellenar(boca, piel)
            l.trazar(boca, contorno)
            for n in 0...6 {
                let t = CGFloat(n) / 6
                let x = 39 + 22 * t, y = 82 + 13.6 * t * (1 - t) * 2
                l.forma(circulo(x, y, 1.5), blanco, borde: 1, sombra: 0)
            }
            l.forma(gota(50, 92.5, 0.55), color(0x8656E8), borde: 1.2, sombra: 0)
        case .manto:
            l.forma(torso, ropa)
            let armino = trazado { q in
                q.move(to: pt(14, 89))
                q.addQuadCurve(to: pt(86, 89), control: pt(50, 111))
                q.addLine(to: pt(68.5, 77.5))
                q.addQuadCurve(to: pt(31.5, 77.5), control: pt(50, 94))
                q.closeSubpath()
            }
            l.forma(armino, color(0xF6F6F9))
            l.trazar(trazado { q in
                for s in [(25, 88), (35, 92.5), (65, 92.5), (75, 88), (44, 95), (56, 95)] as [(CGFloat, CGFloat)] {
                    q.move(to: pt(s.0, s.1)); q.addLine(to: pt(s.0, s.1 + 3.2))
                }
            }, 2.3)
        case .traje:
            l.forma(torso, ropa)
            l.forma(poligono([(43, 79.5), (57, 79.5), (50, 99)]), blanco, sombra: 0)
            let solapa = poligono([(43.5, 79), (35, 81), (40, 93.5), (48, 101), (50, 98)])
            for q in [solapa, espejo(solapa)] { l.forma(q, color(tono(p.colorRopa, 1.16)), sombra: 0.2) }
            let lazo = poligono([(50, 85.5), (42, 81), (42, 90)])
            for q in [lazo, espejo(lazo)] { l.forma(q, rojo, borde: fino) }
            l.forma(circulo(50, 85.5, 2.5), rojo, borde: fino, sombra: 0)
        case .chaleco:
            // El chaleco tejido de Paltosky: cuello grueso, dos franjas negras, un botón negro, uno plateado y un pin.
            l.rellenar(torso, ropa)
            l.dentro(torso) {
                for y in [90, 97] as [CGFloat] {
                    l.trazar(trazado { q in q.move(to: pt(4, y + 4)); q.addQuadCurve(to: pt(96, y + 4), control: pt(50, y - 4)) }, 2.8, tinta)
                }
            }
            l.sombrear(torso)
            l.trazar(torso, contorno)
            let tejido = caja(31.5, 73.5, 37, 11, 5.5)
            l.forma(tejido, ropa)
            l.dentro(tejido) {
                l.trazar(trazado { q in
                    for x in stride(from: 36.5, through: 63.5, by: 4.5) { q.move(to: pt(CGFloat(x), 75.5)); q.addLine(to: pt(CGFloat(x), 82.5)) }
                }, 1.3, ropaOscura)
            }
            l.trazar(tejido, contorno)
            l.rellenar(circulo(50, 87, 1.7), tinta)
            if !simple { l.rellenar(circulo(49.4, 86.4, 0.5), CGColor(gray: 1, alpha: 0.6)) }
            l.forma(circulo(44.6, 93.6, 2.1), color(0xDADDE5), borde: 1.2, sombra: 0)
            l.forma(caja(55.4, 88.4, 5.8, 5.8, 1.6), oro, borde: 1.2, sombra: 0)
            if !simple { l.rellenar(circulo(58.3, 91.3, 1.4), blanco) }
        }
        if let capa = p.capa, !p.cuelloAlto {
            // El cuello de la capa, sobre los hombros, y su broche.
            let banda = trazado { q in
                q.move(to: pt(20, 86))
                q.addQuadCurve(to: pt(80, 86), control: pt(50, 104))
                q.addLine(to: pt(69, 79))
                q.addQuadCurve(to: pt(31, 79), control: pt(50, 95.5))
                q.closeSubpath()
            }
            l.forma(banda, color(tono(capa, 0.8)))
            l.forma(circulo(50, 91.5, 3.2), oro, borde: fino, sombra: 0)
        }
        if p.peinado == .trenza {
            // La trenza cae por delante del hombro.
            for (n, y) in ([91, 81.5, 72, 62.5] as [CGFloat]).enumerated() {
                l.forma(elipse(n % 2 == 0 ? 20.5 : 23.5, y, 6, 6.6), pelo)
            }
            l.forma(caja(15.5, 96, 10, 4.5, 2), rojo, borde: fino, sombra: 0)
        }

        // 4. Orejas y cabeza.
        for s in (panda ? [] : [-1, 1]) as [CGFloat] {
            let x = 50 + s * (m.w - 0.5)
            l.forma(elipse(x, 47.5, 5, 6.4), piel, sombra: 0)
            l.trazar(trazado { q in
                q.move(to: pt(x + s * 1.6, 44.5)); q.addQuadCurve(to: pt(x + s * 1.6, 50.5), control: pt(x + s * 4.2, 47.5))
            }, 1.3, pielSombra)
        }
        if p.aros {
            for s in [-1, 1] as [CGFloat] { l.forma(circulo(50 + s * (m.w + 0.5), 56.5, 2.5), oro, borde: 1.3, sombra: 0) }
        }
        if p.sombrero == .casco {
            // Las carrilleras del casco bajan por detrás de las mejillas.
            let carrillera = trazado { q in
                q.move(to: pt(20, 34)); q.addLine(to: pt(31, 34))
                q.addCurve(to: pt(27, 61), control1: pt(30, 45), control2: pt(30.5, 55))
                q.addQuadCurve(to: pt(19.5, 50), control: pt(20.5, 58))
                q.closeSubpath()
            }
            for q in [carrillera, espejo(carrillera)] { l.forma(q, aceroOscuro) }
        }
        l.forma(craneo, piel, sombra: 0.11)

        // 5. El pelo de adelante: su sombra sobre la frente, el pelo y la línea donde nace.
        if let linea = lineaDePelo(p.peinado, m), !cubre || [.flequillo, .coletas, .largo].contains(p.peinado) {
            let frente = zona(sobre: linea)
            l.dentro(craneo) {
                l.rellenar(corrido(frente, 0, 2.8), CGColor(gray: 0, alpha: 0.13))
                l.rellenar(frente, pelo)
                l.trazar(linea, contorno)
            }
            l.trazar(craneo, contorno)
            // Donde hay pelo, la línea del cráneo se pierde dentro de él.
            l.dentro(frente) { l.trazar(craneo, contorno + 0.5, pelo) }
            if !cubre {
                switch p.peinado {
                case .corto, .mono, .trenza, .flequillo, .coletas:
                    l.brillo(trazado { q in q.move(to: pt(31.5, 22.5)); q.addQuadCurve(to: pt(46, 17), control: pt(37, 17.5)) })
                case .largo:
                    l.brillo(trazado { q in q.move(to: pt(29, 27)); q.addQuadCurve(to: pt(42, 18.5), control: pt(33, 20)) })
                    l.brillo(trazado { q in q.move(to: pt(24, 62)); q.addQuadCurve(to: pt(22.5, 76), control: pt(21.5, 69)) }, ancho: 1.8, alfa: 0.3)
                case .pico:
                    l.brillo(trazado { q in q.move(to: pt(36, 24)); q.addQuadCurve(to: pt(44, 18.5), control: pt(38.5, 19.5)) }, ancho: 1.6)
                    l.brillo(trazado { q in q.move(to: pt(62, 22)); q.addQuadCurve(to: pt(56, 18), control: pt(60, 19)) }, ancho: 1.3, alfa: 0.3)
                case .rizado, .puntas, .mechones, .calvo:
                    break
                }
            }
        } else if cubre, ![.mechones, .calvo].contains(p.peinado) {
            // Con sombrero, del pelo corto solo asoman las patillas.
            let patilla = trazado { q in
                q.move(to: pt(50 - m.w - 3, 32)); q.addLine(to: pt(50 - m.w + 6.5, 32))
                q.addCurve(to: pt(50 - m.w + 1.6, 47.5), control1: pt(50 - m.w + 6, 39), control2: pt(50 - m.w + 3.5, 44))
                q.addLine(to: pt(50 - m.w - 3, 47.5))
                q.closeSubpath()
            }
            l.dentro(craneo) { for q in [patilla, espejo(patilla)] { l.forma(q, pelo, sombra: 0) } }
            l.trazar(craneo, contorno)
        }
        if cubre {
            // La sombra del sombrero sobre la frente.
            l.dentro(craneo) { l.rellenar(CGPath(rect: CGRect(x: 0, y: borde, width: 100, height: 4.2), transform: nil), CGColor(gray: 0, alpha: 0.14)) }
        }
        if p.peinado == .calvo && !cubre {
            l.brillo(trazado { q in q.move(to: pt(33, 28)); q.addQuadCurve(to: pt(44, 22.5), control: pt(37, 23.5)) })
        }

        // 6. La cara.
        let ox: CGFloat = panda ? 12.4 : 10.8, oy = m.ojos
        if panda {
            caraDePanda(p, c, m, en: l, ox: ox, parpadeo: parpadeo, simple: simple)
        } else {
            if p.rasgos.contains(.rombo) {
                l.forma(poligono([(50 - ox, oy - 12.5), (50 - ox + 6.8, oy), (50 - ox, oy + 12.5), (50 - ox - 6.8, oy)]),
                        color(tono(p.colorRopa, 1.6)), borde: 1.2, sombra: 0)
            }
            if c.rubor > 0 {
                l.rellenar(elipse(50 - m.w + 8.5, oy + 9.5, 4.8, 3.3), color(0xFF5E8E, alfa: c.rubor))
                l.rellenar(elipse(50 + m.w - 8.5, oy + 9.5, 4.8, 3.3), color(0xFF5E8E, alfa: c.rubor))
            }
            if p.rasgos.contains(.pecas) && !simple {
                for s in [-1, 1] as [CGFloat] {
                    for d in [(13.5, 8), (17, 9.6), (15.2, 11.4)] as [(CGFloat, CGFloat)] {
                        l.rellenar(circulo(50 + s * d.0, oy + d.1 - 1.5, 0.85), color(tono(p.piel, 0.66)))
                    }
                }
            }
            if p.rasgos.contains(.arrugas) && !simple {
                l.trazar(trazado { q in
                    q.move(to: pt(41, oy - 15.5)); q.addQuadCurve(to: pt(59, oy - 15.5), control: pt(50, oy - 17.5))
                    q.move(to: pt(43.5, oy - 19)); q.addQuadCurve(to: pt(56.5, oy - 19), control: pt(50, oy - 20.6))
                    for s in [-1, 1] as [CGFloat] {
                        q.move(to: pt(50 + s * 18.6, oy + 4.5)); q.addLine(to: pt(50 + s * 20.6, oy + 6.5))
                        q.move(to: pt(50 + s * 5.5, m.boca - 4)); q.addQuadCurve(to: pt(50 + s * 8.5, m.boca + 2.5), control: pt(50 + s * 9, m.boca - 2))
                    }
                }, 1.3, pielSombra)
            }
            if p.rasgos.contains(.cicatriz) && !simple {
                l.trazar(trazado { q in
                    q.move(to: pt(65, oy + 7)); q.addLine(to: pt(70, oy + 14))
                    q.move(to: pt(65.2, oy + 10.6)); q.addLine(to: pt(68, oy + 8.8))
                    q.move(to: pt(67, oy + 13.2)); q.addLine(to: pt(69.8, oy + 11.4))
                }, 1.3, color(tono(p.piel, 0.55)))
            }
            if p.rasgos.contains(.lunar) {
                l.rellenar(circulo(62.5, m.boca - 2.6, 1.05), tinta)
            }

            if p.vello == .barba {
                let barba = trazado { q in
                    q.move(to: pt(50 - m.w - 1.5, 48))
                    q.addCurve(to: pt(50, 92), control1: pt(50 - m.w - 3, 72), control2: pt(36, 92))
                    q.addCurve(to: pt(50 + m.w + 1.5, 48), control1: pt(64, 92), control2: pt(50 + m.w + 3, 72))
                    q.addQuadCurve(to: pt(62, m.boca - 7), control: pt(70, m.boca - 5))
                    q.addCurve(to: pt(38, m.boca - 7), control1: pt(57, m.boca - 11.5), control2: pt(43, m.boca - 11.5))
                    q.addQuadCurve(to: pt(50 - m.w - 1.5, 48), control: pt(30, m.boca - 5))
                    q.closeSubpath()
                }
                l.forma(barba, pelo)
                l.trazar(trazado { q in
                    q.move(to: pt(40, 76)); q.addQuadCurve(to: pt(43, 86), control: pt(40, 82))
                    q.move(to: pt(60, 76)); q.addQuadCurve(to: pt(57, 86), control: pt(60, 82))
                    q.move(to: pt(50, 79)); q.addLine(to: pt(50, 88))
                }, 1.4, color(tono(p.pelo, 0.8)))
            }

            let ceja = luz(p.pelo) < 0.22 ? tinta : color(tono(p.pelo, luz(p.pelo) > 0.85 ? 0.62 : 0.6))
            for lado in [0, 1] {
                let s: CGFloat = lado == 0 ? -1 : 1
                let x = 50 + s * ox
                let cerrado = parpadeo && c.ojos != .arco
                if cerrado {
                    l.trazar(trazado { q in q.move(to: pt(x - 5.4, oy + 0.6)); q.addQuadCurve(to: pt(x + 5.4, oy + 0.6), control: pt(x, oy + 4.4)) }, contorno)
                } else if c.ojos == .arco {
                    l.trazar(trazado { q in q.move(to: pt(x - 5.6, oy + 1.8)); q.addQuadCurve(to: pt(x + 5.6, oy + 1.8), control: pt(x, oy - 6.4)) }, 2.8)
                } else {
                    let grande = c.ojos == .grandes, medio = c.ojos == .medio
                    let rx: CGFloat = grande ? 6.9 : 5.9, ry: CGFloat = grande ? 8.1 : 6.9
                    let ojo = elipse(x, oy, rx, ry)
                    l.rellenar(ojo, blanco)
                    let baja: CGFloat = medio ? 1.3 : 0
                    let iris: CGFloat = grande ? 3.2 : 3.9
                    l.dentro(ojo) {
                        if simple {
                            // De chico, el ojo es blanco con una pupila grande: iris, pupila y brillo juntos se emborronan.
                            l.rellenar(circulo(x + c.mirada.x, oy + c.mirada.y + baja, grande ? 3.2 : 3.9), tinta)
                        } else {
                            l.rellenar(circulo(x + c.mirada.x, oy + c.mirada.y + baja, iris), color(p.ojos))
                            l.rellenar(circulo(x + c.mirada.x, oy + c.mirada.y + baja, iris * 0.52), tinta)
                            l.rellenar(circulo(x + c.mirada.x - 1.3, oy + c.mirada.y + baja - 1.5, grande ? 0.9 : 1.25), blanco)
                        }
                        if medio {
                            l.rellenar(CGPath(rect: CGRect(x: x - 9, y: oy - 10, width: 18, height: 9.4), transform: nil), piel)
                            l.rellenar(CGPath(rect: CGRect(x: x - 9, y: oy - 10, width: 18, height: 9.4), transform: nil), CGColor(gray: 0, alpha: 0.07))
                        }
                    }
                    // De chico no lleva contorno entero, que lo vuelve un anillo: basta la línea de arriba.
                    if !simple { l.trazar(ojo, fino) }
                    // La línea de las pestañas, más gruesa arriba.
                    if medio {
                        l.trazar(trazado { q in q.move(to: pt(x - rx, oy - 0.6)); q.addLine(to: pt(x + rx, oy - 0.6)) }, 2.6)
                    } else {
                        l.dentro(CGPath(rect: CGRect(x: x - 10, y: oy - 12, width: 20, height: 9.6), transform: nil)) { l.trazar(ojo, 2.7) }
                    }
                }
                if p.pestanas && !cerrado {
                    l.trazar(trazado { q in
                        q.move(to: pt(x + s * 5.2, oy - 3.6)); q.addLine(to: pt(x + s * 8.4, oy - 6.2))
                        q.move(to: pt(x + s * 6.1, oy - 1)); q.addLine(to: pt(x + s * 9.4, oy - 2.2))
                    }, 1.5)
                }
                // La ceja: la punta interior es la que queda hacia el centro de la cara.
                var forma = lado == 0 ? c.cejaIzq : c.cejaDer
                if p.cejasBravas { forma.sube -= 1.9; forma.alto += 0.8 }
                let base = oy - 10.4 + forma.alto
                let adentro = pt(x - s * 6, base - forma.sube)
                let afuera = pt(x + s * 6.8, base + forma.sube * 0.6)
                let medio = pt(x, (adentro.y + afuera.y) / 2 - 1.8)
                l.trazar(trazado { q in q.move(to: afuera); q.addQuadCurve(to: adentro, control: medio) }, p.cejasBravas ? 3.8 : 2.8, ceja)
            }

            // La nariz, en un tono de la piel.
            let ny = m.nariz
            switch p.nariz {
            case .chica:
                l.trazar(trazado { q in q.move(to: pt(47.8, ny)); q.addQuadCurve(to: pt(52.2, ny), control: pt(50, ny + 2.8)) }, 1.9, pielSombra)
            case .recta:
                l.trazar(trazado { q in
                    q.move(to: pt(51, ny - 6)); q.addQuadCurve(to: pt(53, ny + 0.6), control: pt(54.4, ny - 1.6))
                    q.addQuadCurve(to: pt(48.4, ny + 1), control: pt(50.8, ny + 2.6))
                }, 1.9, pielSombra)
            case .redonda:
                l.forma(elipse(50, ny, 4.6, 3.9), color(tono(p.piel, 0.86)), borde: 0, sombra: 0.16)
                l.trazar(trazado { q in q.move(to: pt(45.6, ny + 0.6)); q.addQuadCurve(to: pt(54.4, ny + 0.6), control: pt(50, ny + 6)) }, 1.7, pielSombra)
            case .aguilena:
                l.trazar(trazado { q in
                    q.move(to: pt(50.6, ny - 8)); q.addLine(to: pt(54.4, ny + 0.8)); q.addLine(to: pt(48.4, ny + 1.6))
                }, 2, pielSombra)
            }

            let conBigote = p.vello == .bigote || p.vello == .manubrio
            let by = m.boca + (conBigote ? 1.5 : 0)
            // Sobre una barba clara la boca se ve igual; sobre una oscura, se dibuja en claro.
            dibujarBoca(c.boca, en: l, by: by, trazo: p.vello == .barba && luz(p.pelo) < 0.3 ? blanco : tinta)
            if p.vello == .bigote || p.vello == .barba {
                let media = trazado { q in
                    q.move(to: pt(50, ny + 3.4))
                    q.addCurve(to: pt(36.5, ny + 7.5), control1: pt(45, ny + 1.6), control2: pt(39, ny + 3.2))
                    q.addCurve(to: pt(50, ny + 7.2), control1: pt(41, ny + 10), control2: pt(46, ny + 9.4))
                    q.closeSubpath()
                }
                l.silueta([media, espejo(media)], p.vello == .barba ? color(tono(p.pelo, 0.92)) : pelo, sombra: 0.12)
            }
            if p.vello == .manubrio {
                let media = trazado { q in
                    q.move(to: pt(50, ny + 4.2))
                    q.addCurve(to: pt(33, ny + 1.2), control1: pt(43, ny + 9), control2: pt(34.5, ny + 9))
                    q.addCurve(to: pt(36, ny - 2.2), control1: pt(32.2, ny - 1), control2: pt(34.4, ny - 2.6))
                    q.addCurve(to: pt(50, ny + 2.2), control1: pt(37, ny + 3.6), control2: pt(44, ny + 3.6))
                    q.closeSubpath()
                }
                l.silueta([media, espejo(media)], pelo, sombra: 0)
                l.forma(poligono([(46, by + 5.5), (54, by + 5.5), (50, by + 15)]), pelo, borde: fino, sombra: 0)
            }
        }

        switch p.lentes {
        case .ninguno: break
        case .redondos, .deSol:
            let sol = p.lentes == .deSol
            for s in [-1, 1] as [CGFloat] {
                let lente = circulo(50 + s * ox, oy, 8.6)
                l.rellenar(lente, sol ? color(0x26262E, alfa: 0.92) : color(0xCFE8FF, alfa: 0.3))
                if sol {
                    l.dentro(lente) {
                        l.brillo(trazado { q in q.move(to: pt(50 + s * ox - 5, oy + 1)); q.addLine(to: pt(50 + s * ox + 1, oy - 6)) }, ancho: 2.4, alfa: 0.35)
                    }
                }
                l.trazar(lente, 2.3)
                l.trazar(trazado { q in q.move(to: pt(50 + s * (ox + 8.6), oy - 1)); q.addLine(to: pt(50 + s * (m.w + 0.5), oy - 2.5)) }, 2)
            }
            l.trazar(trazado { q in q.move(to: pt(50 - ox + 8.4, oy - 1.4)); q.addQuadCurve(to: pt(50 + ox - 8.4, oy - 1.4), control: pt(50, oy - 3.6)) }, 2.3)
        case .monoculo:
            l.trazar(trazado { q in
                q.move(to: pt(50 + ox + (panda ? 8.6 : 7), oy + (panda ? 7.6 : 6))); q.addCurve(to: pt(72, 88), control1: pt(78, oy + 14), control2: pt(79, 78))
            }, 1.3, oroOscuro)
            let lente = circulo(50 + ox, panda ? oy + 0.6 : oy, panda ? 11 : 9)
            l.rellenar(lente, color(0xCFE8FF, alfa: panda ? 0.1 : 0.32))
            l.trazar(lente, 3.8)
            l.trazar(lente, 1.9, oro)
            l.dentro(lente) {
                l.brillo(trazado { q in q.move(to: pt(50 + ox - 5, oy + 1)); q.addLine(to: pt(50 + ox, oy - 5.5)) }, ancho: 1.8, alfa: 0.6)
            }
        }

        // 7. El sombrero, encima de todo lo de la cabeza.
        let tonoSombrero = color(p.colorSombrero), tonoOscuro = color(tono(p.colorSombrero, 0.74))
        switch p.sombrero {
        case .ninguno: break
        case .gorra:
            let copa = trazado { q in
                q.move(to: pt(19.5, 34)); q.addCurve(to: pt(80.5, 34), control1: pt(19.5, -3), control2: pt(80.5, -3)); q.closeSubpath()
            }
            l.forma(copa, tonoSombrero)
            l.dentro(copa) {
                l.trazar(trazado { q in
                    q.move(to: pt(50, 6.5)); q.addQuadCurve(to: pt(33, 34), control: pt(36, 14))
                    q.move(to: pt(50, 6.5)); q.addQuadCurve(to: pt(67, 34), control: pt(64, 14))
                }, 1.3, tonoOscuro)
            }
            let visera = trazado { q in
                q.move(to: pt(44, 30.5))
                q.addCurve(to: pt(93, 36), control1: pt(62, 26.5), control2: pt(86, 28.5))
                q.addCurve(to: pt(48, 38.5), control1: pt(84, 41), control2: pt(64, 40.5))
                q.closeSubpath()
            }
            l.forma(visera, tonoOscuro)
            l.forma(circulo(50, 7, 2.5), tonoSombrero, borde: fino, sombra: 0)
            l.forma(circulo(37.5, 22.5, 4.6), blanco, borde: fino, sombra: 0)
            l.rellenar(estrella(37.5, 22.5, 3.2, puntas: 5, hondo: 0.5), tonoSombrero)
        case .palta:
            // La capucha de palta: la cáscara oscura por fuera y la pulpa clara alrededor de la cara.
            let pulpa = trazado { q in
                q.move(to: pt(50 - m.w + 1.5, 62))
                if panda {
                    // En el panda la pulpa va algo metida: se ve el borde de cáscara, como en el peluche.
                    q.addCurve(to: pt(50, 13.2), control1: pt(16.5, 41), control2: pt(27.5, 13.2))
                    q.addCurve(to: pt(50 + m.w - 1.5, 62), control1: pt(72.5, 13.2), control2: pt(83.5, 41))
                } else {
                    q.addCurve(to: pt(50, 10.5), control1: pt(14, 40), control2: pt(26, 10.5))
                    q.addCurve(to: pt(50 + m.w - 1.5, 62), control1: pt(74, 10.5), control2: pt(86, 40))
                }
                if panda {
                    q.addCurve(to: pt(50, 29.5), control1: pt(81, 41), control2: pt(71, 29.5))
                    q.addCurve(to: pt(50 - m.w + 1.5, 62), control1: pt(29, 29.5), control2: pt(19, 41))
                } else {
                    q.addCurve(to: pt(50, 31), control1: pt(77, 44), control2: pt(66, 31))
                    q.addCurve(to: pt(50 - m.w + 1.5, 62), control1: pt(34, 31), control2: pt(23, 44))
                }
                q.closeSubpath()
            }
            l.forma(pulpa, color(0xC9E265))
            l.trazar(trazado { q in q.move(to: pt(30, 26)); q.addQuadCurve(to: pt(44, 16.5), control: pt(35, 18.5)) }, 2, color(0xE6F49B))
        case .mago:
            let ala = elipse(50, 32, 38, 6.6)
            let cono = trazado { q in
                q.move(to: pt(24, 31))
                q.addCurve(to: pt(63, -4), control1: pt(34, 14), control2: pt(46, -2))
                q.addCurve(to: pt(77, 5), control1: pt(70, -5), control2: pt(76, 0))
                q.addCurve(to: pt(68, 5.5), control1: pt(74, 3.5), control2: pt(71, 3.5))
                q.addCurve(to: pt(76, 31), control1: pt(72, 14), control2: pt(75, 23))
                q.closeSubpath()
            }
            l.forma(ala, tonoOscuro)
            l.forma(cono, tonoSombrero)
            l.dentro(cono) { l.forma(CGPath(rect: CGRect(x: 20, y: 24.5, width: 60, height: 5.4), transform: nil), oro, borde: fino, sombra: 0) }
            l.trazar(cono, contorno)
            l.forma(estrella(47, 14.5, 4.2, puntas: 5, hondo: 0.5), oro, borde: 1.2, sombra: 0)
            l.forma(estrella(60, 20, 2.6, puntas: 5, hondo: 0.5), oro, borde: 1, sombra: 0)
        case .corona:
            let aro = trazado { q in
                q.move(to: pt(29, 28.5)); q.addLine(to: pt(27, 9.5)); q.addLine(to: pt(38, 18)); q.addLine(to: pt(50, 5.5))
                q.addLine(to: pt(62, 18)); q.addLine(to: pt(73, 9.5)); q.addLine(to: pt(71, 28.5))
                q.addQuadCurve(to: pt(29, 28.5), control: pt(50, 32))
                q.closeSubpath()
            }
            l.forma(aro, oro)
            l.dentro(aro) { l.trazar(trazado { q in q.move(to: pt(26, 23.5)); q.addQuadCurve(to: pt(74, 23.5), control: pt(50, 27)) }, 1.4, oroOscuro) }
            for b in [(27, 9), (50, 5), (73, 9)] as [(CGFloat, CGFloat)] { l.forma(circulo(b.0, b.1, 2.5), oro, borde: fino, sombra: 0) }
            l.forma(circulo(50, 20, 2.6), rojo, borde: 1.3, sombra: 0)
            l.forma(circulo(38.5, 23.5, 1.8), color(0x3F7BF6), borde: 1.1, sombra: 0)
            l.forma(circulo(61.5, 23.5, 1.8), color(0x3F7BF6), borde: 1.1, sombra: 0)
        case .tiara:
            let aro = trazado { q in
                q.move(to: pt(30, 28)); q.addQuadCurve(to: pt(39, 20), control: pt(31.5, 20.5))
                q.addQuadCurve(to: pt(50, 10), control: pt(42, 11)); q.addQuadCurve(to: pt(61, 20), control: pt(58, 11))
                q.addQuadCurve(to: pt(70, 28), control: pt(68.5, 20.5))
                q.addQuadCurve(to: pt(30, 28), control: pt(50, 32.5))
                q.closeSubpath()
            }
            l.forma(aro, oro)
            for b in [(50, 9.5, 2.7), (39, 19.5, 2.1), (61, 19.5, 2.1)] as [(CGFloat, CGFloat, CGFloat)] {
                l.forma(circulo(b.0, b.1, b.2), blanco, borde: 1.3, sombra: 0)
            }
            l.forma(gota(50, 22.5, 0.6), color(0x8656E8), borde: 1.2, sombra: 0)
        case .coronaReal:
            let terciopelo = trazado { q in
                q.move(to: pt(26, 27)); q.addCurve(to: pt(74, 27), control1: pt(24, 2), control2: pt(76, 2)); q.closeSubpath()
            }
            l.forma(terciopelo, color(0x7A3FD1))
            let arco = trazado { q in
                q.move(to: pt(27, 26)); q.addCurve(to: pt(50, 8), control1: pt(27, 14), control2: pt(40, 8))
                q.addCurve(to: pt(73, 26), control1: pt(60, 8), control2: pt(73, 14))
            }
            l.trazar(arco, 5.4)
            l.trazar(arco, 2.8, oro)
            l.forma(caja(48.4, -1.5, 3.2, 7.5, 1), oro, borde: 1.3, sombra: 0)
            l.forma(caja(45.6, 0.4, 8.8, 3, 1), oro, borde: 1.3, sombra: 0)
            l.forma(circulo(50, 8.5, 3.4), oro, borde: fino, sombra: 0)
            let puntasOro = poligono([(24.5, 27), (22.5, 12.5), (33, 19.5), (41.5, 11), (50, 19.5), (58.5, 11), (67, 19.5), (77.5, 12.5), (75.5, 27)])
            l.forma(puntasOro, oro)
            for b in [(41.5, 21, 0x2FAE68), (58.5, 21, 0x2FAE68), (50, 24, 0xE5281F)] as [(CGFloat, CGFloat, UInt32)] {
                l.forma(circulo(b.0, b.1, 2), color(b.2), borde: 1.1, sombra: 0)
            }
            let piel2 = caja(20.5, 25.5, 59, 9.5, 4.4)
            l.forma(piel2, color(0xF6F6F9))
            l.trazar(trazado { q in
                for x in [29, 39.5, 50, 60.5, 71] as [CGFloat] { q.move(to: pt(x, 28.4)); q.addLine(to: pt(x, 31.6)) }
            }, 2.2)
        case .bufon:
            let cuerno = trazado { q in
                q.move(to: pt(50, 31)); q.addLine(to: pt(50, 12))
                q.addCurve(to: pt(4.5, 27), control1: pt(35, 0), control2: pt(10, 4))
                q.addCurve(to: pt(22, 31), control1: pt(13, 19), control2: pt(19, 24))
                q.closeSubpath()
            }
            l.forma(cuerno, tonoSombrero)
            l.forma(espejo(cuerno), oro)
            let banda = caja(19, 27.5, 62, 8, 3.6)
            l.forma(banda, blanco)
            l.dentro(banda) {
                for (n, x) in stride(from: 24.0, through: 76.0, by: 8.7).enumerated() {
                    let cx = CGFloat(x)
                    l.rellenar(poligono([(cx, 28.2), (cx + 3.4, 31.5), (cx, 34.8), (cx - 3.4, 31.5)]), n % 2 == 0 ? tonoSombrero : oro)
                }
            }
            l.trazar(banda, contorno)
            for b in [(4.5, 29.5), (95.5, 29.5), (50, 10.5)] as [(CGFloat, CGFloat)] {
                l.forma(circulo(b.0, b.1, 3.6), oro, borde: fino)
                l.trazar(trazado { q in q.move(to: pt(b.0, b.1 + 0.6)); q.addLine(to: pt(b.0, b.1 + 3)) }, 1.2)
            }
        case .casco:
            let cresta = trazado { q in
                q.move(to: pt(36, 12))
                q.addCurve(to: pt(60, -4), control1: pt(38, 2), control2: pt(49, -5))
                q.addCurve(to: pt(86, 12), control1: pt(72, -3), control2: pt(82, 3))
                q.addCurve(to: pt(74, 13), control1: pt(81, 10), control2: pt(77, 10.5))
                q.addCurve(to: pt(66, 16), control1: pt(72, 16.5), control2: pt(69, 17.5))
                q.addLine(to: pt(40, 16))
                q.closeSubpath()
            }
            l.forma(cresta, tonoSombrero)
            l.trazar(trazado { q in
                q.move(to: pt(48, 3)); q.addLine(to: pt(50, 12)); q.move(to: pt(58, 0.5)); q.addLine(to: pt(59, 12)); q.move(to: pt(68, 2.5)); q.addLine(to: pt(67, 12.5))
            }, 1.3, tonoOscuro)
            let copa = trazado { q in
                q.move(to: pt(19.5, 35)); q.addCurve(to: pt(80.5, 35), control1: pt(19.5, 1), control2: pt(80.5, 1)); q.closeSubpath()
            }
            l.forma(copa, acero)
            l.brillo(trazado { q in q.move(to: pt(29, 26)); q.addQuadCurve(to: pt(40, 13.5), control: pt(31, 17)) }, ancho: 2.6, alfa: 0.7)
            let banda = caja(18, 30.5, 64, 6.4, 3)
            l.forma(banda, aceroOscuro)
            for x in [24, 37, 50, 63, 76] as [CGFloat] { l.rellenar(circulo(x, 33.7, 1.05), tinta) }
            let visera = caja(33, 19.5, 34, 8.6, 3.4)
            l.forma(visera, color(0xE2E4EA))
            l.trazar(trazado { q in
                for x in [40, 45, 50, 55, 60] as [CGFloat] { q.move(to: pt(x, 22)); q.addLine(to: pt(x, 25.6)) }
            }, 1.5)
        case .mitra:
            let cuerpo = trazado { q in
                q.move(to: pt(25, 33)); q.addCurve(to: pt(50, 0), control1: pt(19, 16), control2: pt(38, 6))
                q.addCurve(to: pt(75, 33), control1: pt(62, 6), control2: pt(81, 16)); q.closeSubpath()
            }
            l.forma(cuerpo, tonoSombrero)
            l.dentro(cuerpo) {
                l.forma(CGPath(rect: CGRect(x: 46.6, y: -4, width: 6.8, height: 40), transform: nil), oro, borde: fino, sombra: 0)
                l.forma(CGPath(rect: CGRect(x: 18, y: 26, width: 64, height: 7), transform: nil), oro, borde: fino, sombra: 0)
            }
            l.trazar(cuerpo, contorno)
            l.trazar(trazado { q in q.move(to: pt(33.5, 14)); q.addLine(to: pt(41.5, 22)) }, 2.4)
        case .almena:
            let torre = poligono([(22.5, 34), (24, 17.5), (20.5, 17.5), (20.5, 5), (30.5, 5), (30.5, 10.5), (40, 10.5), (40, 5), (60, 5), (60, 10.5),
                                  (69.5, 10.5), (69.5, 5), (79.5, 5), (79.5, 17.5), (76, 17.5), (77.5, 34)])
            l.forma(torre, color(0xC2C5CF))
            l.dentro(torre) {
                l.trazar(trazado { q in
                    q.move(to: pt(18, 17.5)); q.addLine(to: pt(82, 17.5))
                    q.move(to: pt(22, 26)); q.addLine(to: pt(78, 26))
                    for x in [35, 65] as [CGFloat] { q.move(to: pt(x, 17.5)); q.addLine(to: pt(x, 26)) }
                    for x in [29, 71] as [CGFloat] { q.move(to: pt(x, 26)); q.addLine(to: pt(x, 34)) }
                }, 1.3, aceroOscuro)
            }
            l.trazar(torre, contorno)
            l.forma(caja(47.6, 19.5, 4.8, 11, 2.4), color(0x3A3A46), borde: fino, sombra: 0)
        case .olla:
            for q in [caja(9.5, 16, 12, 5.6, 2.6), caja(78.5, 16, 12, 5.6, 2.6)] { l.forma(q, color(0x3A3A46)) }
            let olla = trazado { q in
                q.move(to: pt(20.5, 33)); q.addLine(to: pt(22.5, 13))
                q.addQuadCurve(to: pt(30, 6), control: pt(23, 6)); q.addLine(to: pt(70, 6))
                q.addQuadCurve(to: pt(77.5, 13), control: pt(77, 6)); q.addLine(to: pt(79.5, 33))
                q.closeSubpath()
            }
            l.forma(olla, acero)
            l.brillo(trazado { q in q.move(to: pt(29, 26)); q.addLine(to: pt(30.5, 13.5)) }, ancho: 2.8, alfa: 0.75)
            l.trazar(trazado { q in q.move(to: pt(59, 12)); q.addQuadCurve(to: pt(68, 17), control: pt(65, 12)) }, 1.4, aceroOscuro)
            l.forma(caja(17.5, 29.5, 65, 6.6, 3.2), aceroOscuro)
        }

        // 8. Lo que flota alrededor: sudor, lágrimas, estrellas.
        let agua = color(0x8FD0FF)
        switch gesto {
        case .preocupado:
            l.forma(gota(50 + m.w + 5, 30), agua, borde: fino, sombra: 0)
        case .asustado:
            l.forma(gota(50 + m.w + 5.5, 29), agua, borde: fino, sombra: 0)
            l.forma(gota(50 - m.w - 5, 36, 0.8), agua, borde: fino, sombra: 0)
            l.rellenar(caja(89, 6, 5.4, 13.5, 2.7), rojo)
            l.rellenar(circulo(91.7, 24.5, 3), rojo)
        case .triste:
            l.forma(gota(50 - ox - 5.5, oy + 12, 0.75), agua, borde: 1.4, sombra: 0)
        case .pensando:
            for (n, x) in ([82, 88.5, 95] as [CGFloat]).enumerated() {
                l.rellenar(circulo(x, 14 - CGFloat(n) * 1.6, 2.1), color(0x9A9DAA))
            }
        case .festejando:
            for s in [(9, 15, 6.5), (92, 11, 5.2), (94, 46, 3.6), (6, 48, 3.2)] as [(CGFloat, CGFloat, CGFloat)] {
                l.forma(estrella(s.0, s.1, s.2), oro, borde: 1.4, sombra: 0)
            }
        case .tranquilo, .contento, .enojado, .confiado:
            break
        }
        ctx.restoreGState()
    }

    /// El personaje sobre su círculo de color: la cabeza y el sombrero pueden salirse por arriba, el cuerpo se corta abajo.
    /// Con `acercar` mayor que 1 es un primer plano: la cara al centro del círculo, para elegir entre caras o peinados.
    static func retrato(_ p: Personaje, gesto: Gesto, parpadeo: Bool = false, fondo: UInt32, acercar: CGFloat = 1,
                        en ctx: CGContext, caja destino: CGRect) {
        let lado = min(destino.width, destino.height)
        let centro = CGPoint(x: destino.midX, y: destino.midY + lado * 0.04)
        let r = lado * 0.44
        let disco = CGPath(ellipseIn: CGRect(x: centro.x - r, y: centro.y - r, width: 2 * r, height: 2 * r), transform: nil)
        ctx.addPath(disco); ctx.setFillColor(color(fondo)); ctx.fillPath()
        ctx.saveGState()
        let recorte = CGMutablePath()
        recorte.addPath(disco)
        recorte.addRect(CGRect(x: destino.minX - lado, y: destino.minY - lado, width: destino.width + 2 * lado, height: centro.y - destino.minY + lado))
        ctx.addPath(recorte); ctx.clip()
        let k = lado * 0.9 * max(1, acercar)
        // De lejos, el cuerpo se apoya en el borde de abajo del círculo; de cerca, la cara queda en su centro.
        let arriba = acercar > 1 ? centro.y - k * 0.47 : centro.y + r - k
        dibujar(p, gesto: gesto, parpadeo: parpadeo, en: ctx, caja: CGRect(x: destino.midX - k / 2, y: arriba, width: k, height: k))
        ctx.restoreGState()
    }

    /// El personaje en primer plano llenando una ficha, sin círculo: lo que sobra se corta en el borde.
    /// `acercar` dice cuánto del dibujo entra (con 1,25 se ve desde la punta del peinado hasta los hombros) y `centro`,
    /// qué altura del dibujo, de 0 a 100, queda al medio de la ficha.
    static func ficha(_ p: Personaje, gesto: Gesto = .tranquilo, acercar: CGFloat, centro: CGFloat, en ctx: CGContext,
                      caja destino: CGRect) {
        let k = min(destino.width, destino.height) * acercar
        ctx.saveGState()
        ctx.clip(to: destino)
        dibujar(p, gesto: gesto, en: ctx, caja: CGRect(x: destino.midX - k / 2, y: destino.midY - k * centro / 100, width: k, height: k))
        ctx.restoreGState()
    }

    // MARK: El elenco

    /// El personaje de partida de quien juega.
    static let jugador = Personaje()
    static let fondoJugador: UInt32 = 0xD5E6FF

    // MARK: Las hojas para revisar

    private static func texto(_ s: String, en ctx: CGContext, x: CGFloat, y: CGFloat, tamano: CGFloat, negrita: Bool = false,
                              color tono: CGColor = tinta, centrado: Bool = true) {
        guard let fuente = CTFontCreateUIFontForLanguage(negrita ? .emphasizedSystem : .system, tamano, nil) else { return }
        let atributos: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): fuente,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): tono,
        ]
        let renglon = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: atributos))
        let ancho = CGFloat(CTLineGetTypographicBounds(renglon, nil, nil, nil))
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.translateBy(x: centrado ? x - ancho / 2 : x, y: y)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textPosition = .zero
        CTLineDraw(renglon, ctx)
        ctx.restoreGState()
    }

    private typealias Ficha = (personaje: Personaje, gesto: Gesto, fondo: UInt32, titulo: String, bajada: String)

    private static func hoja(filas: [(rotulo: String, fichas: [Ficha])], columnas: Int, lado: CGFloat) -> CGImage? {
        let hueco = lado * 0.1, margen = lado * 0.24
        let ancho = margen * 2 + lado * CGFloat(columnas) + hueco * CGFloat(columnas - 1)
        let alto = lado * 1.62
        guard let ctx = DibujoMarca.contexto(ancho: Int(ancho), alto: Int(margen + alto * CGFloat(filas.count))) else { return nil }
        ctx.setFillColor(DibujoMarca.blanco)
        ctx.fill(CGRect(x: 0, y: 0, width: ancho, height: margen + alto * CGFloat(filas.count)))
        let gris = color(0x6E6E78)
        for (f, fila) in filas.enumerated() {
            let arriba = margen + CGFloat(f) * alto
            texto(fila.rotulo, en: ctx, x: margen, y: arriba + lado * 0.12, tamano: lado * 0.12, negrita: true, centrado: false)
            for (n, ficha) in fila.fichas.enumerated() {
                let x = margen + CGFloat(n) * (lado + hueco), y = arriba + lado * 0.22
                retrato(ficha.personaje, gesto: ficha.gesto, fondo: ficha.fondo, en: ctx, caja: CGRect(x: x, y: y, width: lado, height: lado))
                texto(ficha.titulo, en: ctx, x: x + lado / 2, y: y + lado * 1.13, tamano: lado * 0.095, negrita: true)
                if !ficha.bajada.isEmpty { texto(ficha.bajada, en: ctx, x: x + lado / 2, y: y + lado * 1.25, tamano: lado * 0.08, color: gris) }
            }
        }
        return ctx.makeImage()
    }

    /// Una hoja con el personaje de quien juega en cada gesto, con cosas de la tienda, y los ocho rivales.
    static func hoja() -> CGImage? {
        let caras: [Ficha] = [
            (jugador, .tranquilo, fondoJugador, "Tranquilo", "le toca jugar"), (jugador, .pensando, fondoJugador, "Pensando", "eligió una pieza"),
            (jugador, .contento, fondoJugador, "Contento", "capturó algo"), (jugador, .preocupado, fondoJugador, "Preocupado", "una pieza suya peligra"),
            (jugador, .asustado, fondoJugador, "Asustado", "le dieron jaque"), (jugador, .triste, fondoJugador, "Triste", "perdió la partida"),
            (jugador, .festejando, fondoJugador, "Festejando", "ganó la partida"), (jugador, .confiado, fondoJugador, "Confiado", "va ganando"),
        ]
        var a = jugador; a.sombrero = .gorra
        var b = jugador; b.peinado = .coletas; b.pelo = 0x23222A; b.piel = 0xD49A6A; b.colorRopa = 0xFF5C93; b.pestanas = true
        var c = jugador; c.peinado = .puntas; c.pelo = 0x3F7BF6; c.piel = 0xFFDCC2; c.colorRopa = 0x2FAE68; c.lentes = .redondos
        var d = jugador; d.peinado = .rizado; d.pelo = 0x23222A; d.piel = 0x9A6240; d.colorRopa = 0xFFC43D; d.sombrero = .corona
        var e = jugador; e.peinado = .largo; e.pelo = 0xD9622B; e.piel = 0xFFDCC2; e.colorRopa = 0x17B3AE; e.sombrero = .tiara; e.ojos = 0x3E8E5A
        var f = jugador; f.sombrero = .palta; f.colorRopa = 0x2FAE68
        var g = jugador; g.peinado = .flequillo; g.sombrero = .mago; g.colorSombrero = 0x3F52C9; g.capa = 0x8656E8; g.colorRopa = 0x3F52C9
        var h = jugador; h.peinado = .pico; h.pelo = 0x23222A; h.lentes = .deSol; h.vello = .bigote; h.colorRopa = 0x7C7F8C
        let tienda: [Ficha] = [
            (a, .contento, 0xFFD9D6, "Gorra", "de la tienda"), (b, .tranquilo, 0xFFD6E4, "Coletas", "al crearlo"),
            (c, .pensando, 0xCDEFD9, "Pelo azul", "de la tienda"), (d, .festejando, 0xFFEDB3, "Corona", "de la tienda"),
            (e, .confiado, 0xC8F0EE, "Tiara", "de la tienda"), (f, .contento, 0xE4F2B8, "Capucha de palta", "de la tienda"),
            (g, .tranquilo, 0xDCD9FA, "Sombrero de mago", "de la tienda"), (h, .confiado, 0xDCDFE8, "Lentes de sol", "de la tienda"),
        ]
        let elenco: [Ficha] = Elenco.todos.map { ($0.personaje, $0.gesto, $0.fondo, "\($0.nivel). \($0.nombre)", $0.quien) }
        return hoja(filas: [("Tu personaje y las caras que pone", caras), ("Se arma como quieras y se viste con lo que se gana", tienda),
                            ("Los rivales, del más fácil al más difícil", elenco)], columnas: 8, lado: 200)
    }

    /// Los rivales en grande, para mirar el detalle del dibujo.
    static func hojaGrande() -> CGImage? {
        let elenco: [Ficha] = Elenco.todos.map { ($0.personaje, $0.gesto, $0.fondo, "\($0.nivel). \($0.nombre)", $0.quien) }
        return hoja(filas: [("", Array(elenco[0..<4])), ("", Array(elenco[4..<8]))], columnas: 4, lado: 420)
    }
}
