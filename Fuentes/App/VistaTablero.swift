import SwiftUI

/// El tablero: casillas, marcas, piezas y el gesto de tocar o arrastrar.
/// El bando de la persona va siempre abajo.
struct VistaTablero: View {
    let modelo: ModeloApp
    let lado: CGFloat
    /// En las muestras dibujadas no hay tiempo: lo que se celebra queda quieto, a medio camino.
    var fija = false

    /// La pieza que se lleva con el mouse: de qué casilla salió, dónde va y si ya se movió lo bastante para ser un arrastre.
    private struct Arrastre: Equatable {
        let casilla: Casilla
        var punto: CGPoint
        var movido = false
    }

    @State private var arrastre: Arrastre?
    /// Hay un botón apretado sobre el tablero: los cambios siguientes del gesto son movimiento, no un toque nuevo.
    @State private var apretado = false

    private static let espacio = "tablero"

    private var abajo: Bando { modelo.mesa.humano }
    private var paso: CGFloat { lado / 8 }

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
        ZStack(alignment: .topLeading) {
            casillas
            marcas
            piezas
            peligros
            if let chispa = modelo.chispa {
                VistaChispa(chispa: chispa, centro: Tablero.centro(chispa.casilla, lado: lado, abajo: abajo), paso: paso, fija: fija)
                    .id(chispa.id)
            }
            if let c = modelo.mesa.coronacion { eleccionDeCorona(c) }
        }
        .frame(width: lado, height: lado)
        .clipShape(forma)
        .overlay(forma.strokeBorder(Diseno.tinta.opacity(0.14), lineWidth: 1))
        .contentShape(Rectangle())
        .coordinateSpace(name: Self.espacio)
        .gesture(gesto)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tablero")
    }

    // MARK: Casillas

    private var casillas: some View {
        Canvas { ctx, _ in
            for i in 0..<64 {
                let c = Casilla(i)
                let r = Tablero.rect(c, lado: lado, abajo: abajo)
                ctx.fill(Path(r), with: .color(c.esClara ? Diseno.casillaClara : Diseno.casillaOscura))
            }
        }
        .frame(width: lado, height: lado)
        .accessibilityHidden(true)
    }

    // MARK: Marcas

    /// Lo que se dibuja sobre las casillas y bajo las piezas: la última jugada, la pieza elegida, a dónde puede ir
    /// y el rey en jaque. Todo son áreas llenas de un color, sin líneas: nada cruza una pieza ni se monta sobre otra marca.
    private var marcas: some View {
        let mesa = modelo.mesa
        let posicion = mesa.partida.actual
        let ultima = mesa.partida.ultima
        let seleccion = mesa.seleccion
        let destinos = mesa.destinos
        let reyEnJaque = posicion.enJaque ? posicion.rey(de: posicion.turno) : nil
        return Canvas { ctx, _ in
            func rect(_ c: Casilla) -> CGRect { Tablero.rect(c, lado: lado, abajo: abajo) }
            func disco(en r: CGRect, _ proporcion: CGFloat) -> CGRect {
                let d = diametro(proporcion)
                return CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d)
            }

            // La última jugada: la casilla de salida y la de llegada, pintadas.
            if let ultima {
                for c in [ultima.desde, ultima.hasta] {
                    ctx.fill(Path(rect(c)), with: .color(c.esClara ? Diseno.jugadaClara : Diseno.jugadaOscura))
                }
            }
            // La pieza elegida: su casilla, en el mismo color más vivo.
            if let seleccion {
                ctx.fill(Path(rect(seleccion)), with: .color(seleccion.esClara ? Diseno.elegidaClara : Diseno.elegidaOscura))
            }
            // El rey en jaque: un disco rojo debajo. Se ve también si su casilla está pintada.
            if let reyEnJaque {
                ctx.fill(Path(ellipseIn: disco(en: rect(reyEnJaque), 0.9)), with: .color(Diseno.rojo))
            }
            // A dónde puede ir: un punto en las casillas vacías y las cuatro esquinas en la de una pieza que se puede capturar.
            for c in destinos {
                let r = rect(c)
                if posicion[c] == nil {
                    ctx.fill(Path(ellipseIn: disco(en: r, 0.28)), with: .color(Diseno.destino))
                } else {
                    // Un triángulo en cada esquina: marcan la casilla sin tocar la pieza.
                    let cateto = (paso * 0.24).rounded()
                    var esquinas = Path()
                    for (x, y, dx, dy) in [(r.minX, r.minY, 1.0, 1.0), (r.maxX, r.minY, -1.0, 1.0),
                                           (r.minX, r.maxY, 1.0, -1.0), (r.maxX, r.maxY, -1.0, -1.0)] {
                        esquinas.move(to: CGPoint(x: x, y: y))
                        esquinas.addLine(to: CGPoint(x: x + dx * cateto, y: y))
                        esquinas.addLine(to: CGPoint(x: x, y: y + dy * cateto))
                        esquinas.closeSubpath()
                    }
                    ctx.fill(esquinas, with: .color(Diseno.captura))
                }
            }
        }
        .frame(width: lado, height: lado)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Un diámetro en píxeles enteros y de la misma paridad que la casilla: el círculo queda centrado sin medio píxel
    /// de corrimiento, que es lo que lo emborrona.
    private func diametro(_ proporcion: CGFloat) -> CGFloat {
        let d = (paso * proporcion).rounded()
        return Int(d) % 2 == Int(paso.rounded()) % 2 ? d : d + 1
    }

    // MARK: Piezas

    private var piezas: some View {
        let tamano = paso * 0.92
        return ZStack(alignment: .topLeading) {
            ForEach(modelo.mesa.fichas) { ficha in
                let enMano = arrastre?.casilla == ficha.casilla && arrastre?.movido == true
                let centro = enMano ? (arrastre?.punto ?? .zero) : Tablero.centro(ficha.casilla, lado: lado, abajo: abajo)
                VistaPieza(pieza: ficha.pieza)
                    .frame(width: tamano, height: tamano)
                    .scaleEffect(enMano ? 1.12 : 1)
                    .shadow(color: .black.opacity(enMano ? 0.25 : 0), radius: enMano ? 6 : 0, y: enMano ? 4 : 0)
                    .position(centro)
                    .zIndex(enMano ? 2 : 1)
            }
        }
        .frame(width: lado, height: lado)
        .allowsHitTesting(false)
    }

    // MARK: Peligro

    /// Las piezas propias que el rival puede capturar ganando material: un aviso rojo en la esquina de su casilla.
    /// Es lo que tiene preocupado al personaje.
    private var peligros: some View {
        let casillas = modelo.mesa.enPeligro
        return Canvas { ctx, _ in
            for c in casillas {
                let r = Tablero.rect(c, lado: lado, abajo: abajo)
                let d = (paso * 0.3).rounded(), margen = (paso * 0.04).rounded()
                let disco = CGRect(x: r.maxX - d - margen, y: r.minY + margen, width: d, height: d)
                // Un borde blanco de dos píxeles por fuera lo separa de la pieza y de la casilla.
                ctx.fill(Path(ellipseIn: disco.insetBy(dx: -2, dy: -2)), with: .color(.white))
                ctx.fill(Path(ellipseIn: disco), with: .color(Diseno.rojo))
                var signo = Path()
                signo.move(to: CGPoint(x: disco.midX, y: disco.minY + d * 0.25))
                signo.addLine(to: CGPoint(x: disco.midX, y: disco.minY + d * 0.55))
                ctx.stroke(signo, with: .color(.white), style: StrokeStyle(lineWidth: d * 0.14, lineCap: .round))
                let punto = d * 0.16
                ctx.fill(Path(ellipseIn: CGRect(x: disco.midX - punto / 2, y: disco.minY + d * 0.69, width: punto, height: punto)),
                         with: .color(.white))
            }
        }
        .frame(width: lado, height: lado)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Coronar

    /// Las cuatro piezas para elegir, en la columna donde llegó el peón. Un clic fuera cancela.
    private func eleccionDeCorona(_ coronacion: Mesa.Coronacion) -> some View {
        let opciones = Array(zip(Tablero.piezasDeCorona, Tablero.casillasDeCorona(en: coronacion.hasta)))
        let primera = Tablero.rect(opciones[0].1, lado: lado, abajo: abajo)
        let ultima = Tablero.rect(opciones[3].1, lado: lado, abajo: abajo)
        let tira = primera.union(ultima)
        let forma = RoundedRectangle(cornerRadius: paso * 0.12, style: .continuous)
        return ZStack(alignment: .topLeading) {
            Color.white.opacity(0.6)
                .contentShape(Rectangle())
                .onTapGesture { modelo.cancelarCoronacion() }
                .accessibilityLabel("Cancelar")
            forma.fill(Color.white)
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                .frame(width: tira.width, height: tira.height)
                .offset(x: tira.minX, y: tira.minY)
            ForEach(opciones, id: \.0) { tipo, casilla in
                let r = Tablero.rect(casilla, lado: lado, abajo: abajo)
                Button {
                    withAnimation(Diseno.deslizar) { modelo.coronar(tipo) }
                } label: {
                    VistaPieza(pieza: Pieza(bando: modelo.mesa.humano, tipo: tipo))
                        .frame(width: paso * 0.86, height: paso * 0.86)
                        .frame(width: r.width, height: r.height)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Coronar \(tipo.nombre)")
                .offset(x: r.minX, y: r.minY)
            }
            forma.strokeBorder(Diseno.tinta.opacity(0.18), lineWidth: 1)
                .frame(width: tira.width, height: tira.height)
                .offset(x: tira.minX, y: tira.minY)
                .allowsHitTesting(false)
        }
        .frame(width: lado, height: lado, alignment: .topLeading)
    }

    // MARK: Gesto

    /// Un solo gesto para las dos formas de mover: tocar la pieza y después el destino, o arrastrarla hasta él.
    private var gesto: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.espacio))
            .onChanged { g in
                if !apretado {
                    apretado = true
                    guard let c = Tablero.casilla(en: g.startLocation, lado: lado, abajo: abajo) else { return }
                    let eraDestino = modelo.mesa.seleccion != nil && modelo.mesa.seleccion != c && modelo.mesa.destinos.contains(c)
                    if eraDestino {
                        // Tocar el destino de la pieza elegida: la pieza se desliza hasta ahí.
                        withAnimation(Diseno.deslizar) { _ = modelo.apretar(c) }
                    } else {
                        modelo.apretar(c)
                        if modelo.mesa.seleccion == c { arrastre = Arrastre(casilla: c, punto: g.location) }
                    }
                    return
                }
                guard var a = arrastre else { return }
                a.punto = g.location
                let dx = g.location.x - g.startLocation.x, dy = g.location.y - g.startLocation.y
                if dx * dx + dy * dy > 16 { a.movido = true }
                arrastre = a
            }
            .onEnded { g in
                defer {
                    apretado = false
                    arrastre = nil
                }
                guard let a = arrastre else { return }
                let destino = Tablero.casilla(en: g.location, lado: lado, abajo: abajo)
                if a.movido {
                    // La pieza ya está bajo el mouse: cae donde se suelta, sin deslizarse desde su casilla.
                    let movio = modelo.soltar(en: destino)
                    if !movio {
                        // No valía: vuelve a su casilla.
                        withAnimation(Diseno.deslizar) { arrastre = nil }
                    }
                } else {
                    modelo.soltar(en: a.casilla)
                }
            }
    }
}
