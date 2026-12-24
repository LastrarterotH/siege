import CoreGraphics
import Foundation

/// Las seis piezas, dibujadas por código en una caja de 100 × 100 con el origen arriba a la izquierda.
/// Cada pieza es un cuerpo hecho de formas simples que se funden en una sola silueta, más unas pocas líneas de detalle.
/// Solo usa CoreGraphics: lo compilan también la herramienta del ícono y las pruebas.
enum DibujoPiezas {
    struct Figura {
        /// Las formas del cuerpo. Se superponen: juntas hacen la silueta.
        let partes: [CGPath]
        /// Líneas que van encima, en el color contrario al del cuerpo.
        let detalles: CGPath
    }

    /// Grosor del contorno y de las líneas de detalle, en unidades de la caja de 100.
    static let contorno: CGFloat = 3.0
    static let lineaDetalle: CGFloat = 2.4

    static func figura(_ tipo: Tipo) -> Figura { figuras[tipo.rawValue] }

    private static let figuras: [Figura] = Tipo.allCases.map(armar)

    // MARK: Formas

    private static func circulo(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    private static func caja(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat, _ radio: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x: x, y: y, width: ancho, height: alto), cornerWidth: radio, cornerHeight: radio, transform: nil)
    }

    private static func poligono(_ puntos: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        for (i, punto) in puntos.enumerated() {
            if i == 0 { p.move(to: CGPoint(x: punto.0, y: punto.1)) } else { p.addLine(to: CGPoint(x: punto.0, y: punto.1)) }
        }
        p.closeSubpath()
        return p
    }

    private static func trazado(_ dibujar: (CGMutablePath) -> Void) -> CGPath {
        let p = CGMutablePath()
        dibujar(p)
        return p
    }

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    /// El pie que comparten las piezas grandes.
    private static let pie = caja(22, 78, 56, 10, 3)

    /// La falda: del cuello al pie, abriéndose en curva. `arriba` es el medio ancho del cuello.
    private static func falda(desde y: CGFloat, medioAncho arriba: CGFloat, abajo: CGFloat = 19) -> CGPath {
        trazado { p in
            p.move(to: pt(50 - arriba, y))
            p.addLine(to: pt(50 + arriba, y))
            p.addCurve(to: pt(50 + abajo, 79), control1: pt(50 + arriba + 1, y + (79 - y) * 0.45), control2: pt(50 + abajo - 5, 73))
            p.addLine(to: pt(50 - abajo, 79))
            p.addCurve(to: pt(50 - arriba, y), control1: pt(50 - abajo + 5, 73), control2: pt(50 - arriba - 1, y + (79 - y) * 0.45))
            p.closeSubpath()
        }
    }

    private static func armar(_ tipo: Tipo) -> Figura {
        switch tipo {
        case .peon:
            return Figura(partes: [
                circulo(50, 34, 11.5),
                caja(37, 46, 26, 6, 3),
                falda(desde: 50, medioAncho: 6.5, abajo: 18),
                caja(27, 78, 46, 10, 3),
            ], detalles: trazado { _ in })

        case .torre:
            return Figura(partes: [
                poligono([(28, 17), (37.5, 17), (37.5, 24), (45.5, 24), (45.5, 17), (54.5, 17), (54.5, 24), (62.5, 24), (62.5, 17),
                          (72, 17), (72, 34), (28, 34)]),
                poligono([(31, 33), (69, 33), (64.5, 41), (35.5, 41)]),
                poligono([(35.5, 40), (64.5, 40), (67, 72), (33, 72)]),
                caja(28, 70, 44, 9, 3),
                pie,
            ], detalles: trazado { p in
                p.move(to: pt(37, 44)); p.addLine(to: pt(63, 44))
            })

        case .alfil:
            return Figura(partes: [
                circulo(50, 15.5, 4.6),
                trazado { p in
                    p.move(to: pt(50, 19))
                    p.addCurve(to: pt(67, 43), control1: pt(61, 27), control2: pt(67, 36))
                    p.addCurve(to: pt(58, 56), control1: pt(67, 49), control2: pt(63, 54))
                    p.addLine(to: pt(42, 56))
                    p.addCurve(to: pt(33, 43), control1: pt(37, 54), control2: pt(33, 49))
                    p.addCurve(to: pt(50, 19), control1: pt(33, 36), control2: pt(39, 27))
                    p.closeSubpath()
                },
                caja(36, 55, 28, 6, 3),
                falda(desde: 60, medioAncho: 6.5),
                pie,
            ], detalles: trazado { p in
                // El corte de la mitra.
                p.move(to: pt(58.5, 30)); p.addLine(to: pt(50.5, 40.5))
            })

        case .caballo:
            return Figura(partes: [
                trazado { p in
                    p.move(to: pt(33, 79))
                    p.addCurve(to: pt(45, 56), control1: pt(33, 68), control2: pt(44, 66))      // el pecho sube hasta la garganta
                    p.addCurve(to: pt(27, 61), control1: pt(40, 57), control2: pt(33, 62))      // la quijada, hacia el mentón
                    p.addCurve(to: pt(19, 53), control1: pt(23, 61), control2: pt(19, 58))      // el hocico
                    p.addCurve(to: pt(23, 44), control1: pt(18, 49), control2: pt(20, 46))
                    p.addCurve(to: pt(41, 25), control1: pt(29, 40), control2: pt(35, 31))      // la frente
                    p.addCurve(to: pt(46, 11), control1: pt(42, 20), control2: pt(43, 14))      // la oreja
                    p.addCurve(to: pt(54, 19), control1: pt(50, 12), control2: pt(53, 15))
                    p.addCurve(to: pt(76, 48), control1: pt(66, 22), control2: pt(75, 34))      // la crin
                    p.addCurve(to: pt(70, 79), control1: pt(77, 60), control2: pt(73, 70))
                    p.closeSubpath()
                },
                pie,
            ], detalles: trazado { p in
                p.addPath(circulo(37, 36, 1.0))                                                 // el ojo
            })

        case .dama:
            return Figura(partes: [
                poligono([(32, 56), (23, 29), (33, 44), (37, 22), (44, 42), (50, 19), (56, 42), (63, 22), (67, 44), (77, 29), (68, 56)]),
                circulo(23, 26, 3.6), circulo(37, 19, 3.6), circulo(50, 16, 3.6), circulo(63, 19, 3.6), circulo(77, 26, 3.6),
                caja(32, 55, 36, 6, 3),
                falda(desde: 60, medioAncho: 12),
                pie,
            ], detalles: trazado { _ in })

        case .rey:
            return Figura(partes: [
                caja(48.2, 5, 3.6, 21, 1),          // la cruz: un palo fino y un travesaño ancho, para que no se empaste
                caja(39.5, 10.7, 21, 3.6, 1),
                trazado { p in
                    p.move(to: pt(50, 25))
                    p.addCurve(to: pt(73, 37), control1: pt(60, 24), control2: pt(72, 27))
                    p.addCurve(to: pt(65, 56), control1: pt(74, 45), control2: pt(67, 52))
                    p.addLine(to: pt(35, 56))
                    p.addCurve(to: pt(27, 37), control1: pt(33, 52), control2: pt(26, 45))
                    p.addCurve(to: pt(50, 25), control1: pt(28, 27), control2: pt(40, 24))
                    p.closeSubpath()
                },
                caja(32, 55, 36, 6, 3),
                falda(desde: 60, medioAncho: 12),
                pie,
            ], detalles: trazado { p in
                p.move(to: pt(50, 31)); p.addLine(to: pt(50, 50))
            })
        }
    }

    // MARK: Dibujar

    /// Dibuja una pieza dentro de `caja`, en un contexto con el origen arriba a la izquierda.
    /// Las blancas van en blanco con contorno de tinta; las negras, en tinta con los detalles en blanco.
    static func dibujar(_ pieza: Pieza, en ctx: CGContext, caja: CGRect, tinta: CGColor, blanco: CGColor) {
        let figura = figura(pieza.tipo)
        ctx.saveGState()
        ctx.translateBy(x: caja.minX, y: caja.minY)
        ctx.scaleBy(x: caja.width / 100, y: caja.height / 100)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        // El contorno se traza con el doble de grosor por debajo y el relleno lo tapa por dentro:
        // así las formas superpuestas quedan como una sola silueta, sin costuras.
        ctx.setStrokeColor(tinta)
        ctx.setLineWidth(contorno * 2)
        for parte in figura.partes {
            ctx.addPath(parte)
            ctx.strokePath()
        }
        ctx.setFillColor(pieza.bando == .blancas ? blanco : tinta)
        for parte in figura.partes {
            ctx.addPath(parte)
            ctx.fillPath()
        }
        ctx.setStrokeColor(pieza.bando == .blancas ? tinta : blanco)
        ctx.setLineWidth(lineaDetalle)
        ctx.addPath(figura.detalles)
        ctx.strokePath()
        ctx.restoreGState()
    }
}
