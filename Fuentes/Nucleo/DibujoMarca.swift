import CoreGraphics
import Foundation

/// Dibujo de la marca: el rey en tinta y el punto rojo a su lado, como el punto del logotipo.
/// Solo usa CoreGraphics: lo compilan también la herramienta del ícono y las pruebas.
enum DibujoMarca {
    static let espacio = CGColorSpace(name: CGColorSpace.sRGB)!
    static let tinta = CGColor(colorSpace: espacio, components: [0x11 / 255.0, 0x11 / 255.0, 0x13 / 255.0, 1])!
    static let blanco = CGColor(colorSpace: espacio, components: [1, 1, 1, 1])!
    static let rojo = CGColor(colorSpace: espacio, components: [0xE5 / 255.0, 0x28 / 255.0, 0x1F / 255.0, 1])!

    /// Contexto RGBA con origen arriba a la izquierda y unidades en puntos de `ancho` × `alto`.
    static func contexto(ancho: Int, alto: Int, escala: CGFloat = 1) -> CGContext? {
        guard let ctx = CGContext(data: nil, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: espacio, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(alto))
        ctx.scaleBy(x: escala, y: -escala)
        return ctx
    }

    /// Rectángulo de esquinas continuas (como los íconos de macOS) de radio nominal `r`.
    private static func squircle(_ rect: CGRect, radio r: CGFloat) -> CGPath {
        let p = CGMutablePath()
        func esquina(_ t: (CGFloat, CGFloat) -> CGPoint) {
            p.addLine(to: t(1.52866483 * r, 0))
            p.addCurve(to: t(0.63149379 * r, 0.07491139 * r), control1: t(1.08849296 * r, 0), control2: t(0.86840694 * r, 0))
            p.addCurve(to: t(0.07491139 * r, 0.63149379 * r), control1: t(0.37282383 * r, 0.16905899 * r), control2: t(0.16905899 * r, 0.37282383 * r))
            p.addCurve(to: t(0, 1.52866483 * r), control1: t(0, 0.86840694 * r), control2: t(0, 1.08849296 * r))
        }
        p.move(to: CGPoint(x: rect.minX + 1.52866483 * r, y: rect.minY))
        esquina { CGPoint(x: rect.maxX - $0, y: rect.minY + $1) }
        esquina { CGPoint(x: rect.maxX - $1, y: rect.maxY - $0) }
        esquina { CGPoint(x: rect.minX + $0, y: rect.maxY - $1) }
        esquina { CGPoint(x: rect.minX + $1, y: rect.minY + $0) }
        p.closeSubpath()
        return p
    }

    /// Ícono de la app: squircle blanco de 824 dentro de 1024 (retícula de macOS) con el rey y el punto; transparente por fuera.
    static func iconoApp(lado: Int) -> CGImage? {
        guard lado > 0, let ctx = contexto(ancho: lado, alto: lado, escala: CGFloat(lado) / 1024) else { return nil }
        ctx.translateBy(x: 100, y: 100)
        ctx.scaleBy(x: 824.0 / 1024, y: 824.0 / 1024)

        let caja = CGRect(x: 0, y: 0, width: 1024, height: 1024)
        ctx.saveGState()
        ctx.addPath(squircle(caja, radio: 230))
        ctx.clip()
        let degradado = CGGradient(colorsSpace: espacio, colors: [
            blanco,
            CGColor(colorSpace: espacio, components: [0xEE / 255.0, 0xEE / 255.0, 0xF1 / 255.0, 1])!,
        ] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(degradado, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 1024), options: [])
        ctx.restoreGState()

        // Filo: 4 de ancho al 8 % de negro, a 2 del borde.
        ctx.addPath(squircle(CGRect(x: 2, y: 2, width: 1020, height: 1020), radio: 228))
        ctx.setStrokeColor(CGColor(colorSpace: espacio, components: [0, 0, 0, 0.08])!)
        ctx.setLineWidth(4)
        ctx.strokePath()

        // El rey, un poco a la izquierda, y el punto rojo apoyado en la misma línea que su pie.
        let piezaCaja = CGRect(x: 112, y: 132, width: 740, height: 740)
        DibujoPiezas.dibujar(Pieza(bando: .negras, tipo: .rey), en: ctx, caja: piezaCaja, tinta: tinta, blanco: blanco)
        let radio: CGFloat = 50
        let lineaBase = piezaCaja.minY + piezaCaja.height * (88 + DibujoPiezas.contorno) / 100
        ctx.setFillColor(rojo)
        ctx.fillEllipse(in: CGRect(x: 800 - radio, y: lineaBase - 2 * radio, width: 2 * radio, height: 2 * radio))
        return ctx.makeImage()
    }

    /// Una hoja con las doce piezas sobre casillas claras y oscuras, para revisar el dibujo.
    static func hojaDePiezas(casilla lado: Int) -> CGImage? {
        guard let ctx = contexto(ancho: lado * 6, alto: lado * 4) else { return nil }
        let clara = CGColor(colorSpace: espacio, components: [0xF7 / 255.0, 0xF7 / 255.0, 0xF9 / 255.0, 1])!
        let oscura = CGColor(colorSpace: espacio, components: [0xC9 / 255.0, 0xC9 / 255.0, 0xD0 / 255.0, 1])!
        let orden: [Tipo] = [.rey, .dama, .torre, .alfil, .caballo, .peon]
        for fila in 0..<4 {
            for (columna, tipo) in orden.enumerated() {
                let rect = CGRect(x: columna * lado, y: fila * lado, width: lado, height: lado)
                ctx.setFillColor((fila + columna) % 2 == 0 ? clara : oscura)
                ctx.fill(rect)
                let bando: Bando = fila % 2 == 0 ? .blancas : .negras
                // Las dos primeras filas muestran cada pieza en un color de casilla; las dos últimas, en el otro.
                let corrida = fila < 2 ? rect : rect
                DibujoPiezas.dibujar(Pieza(bando: bando, tipo: tipo), en: ctx, caja: corrida.insetBy(dx: CGFloat(lado) * 0.04, dy: CGFloat(lado) * 0.04),
                                     tinta: tinta, blanco: blanco)
            }
        }
        return ctx.makeImage()
    }
}
