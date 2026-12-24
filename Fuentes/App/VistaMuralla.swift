import SwiftUI
import AppKit

/// La muralla del castillo: ocho torres, una por rival, de la más baja a la del jefe final. En cada torre hay un
/// estandarte: gris si el rival sigue cerrado, rojo y ondeando el del rival que espera, y del color de quien juega
/// cuando ya lo venció. Así el avance del asedio se ve de una mirada. Tocar una torre elige a su rival.
///
/// Todo va en puntos enteros, con contorno de tinta de dos píxeles y rellenos planos: se ve nítido en un monitor
/// de un píxel por punto.
///
/// El estandarte que ondea no lo redibuja la app: es una capa que el sistema cambia entre sus tres dibujos. Redibujarlo
/// desde aquí un par de veces por segundo gastaba más de la décima parte de un núcleo; así no gasta nada.
struct VistaMuralla: View {
    let modelo: ModeloApp
    var vivo = true

    static let alto: CGFloat = 92
    /// Dónde pisa todo: la línea del suelo.
    private static let suelo: CGFloat = 82
    private static let anchoTorre: CGFloat = 30
    /// Cuánto sube cada torre desde el suelo, de la primera a la del jefe final.
    private static let alturas: [CGFloat] = [36, 42, 38, 46, 40, 50, 44, 58]

    var body: some View {
        // Ondea solo el estandarte del primer rival que espera: es el que sigue.
        let ondea = vivo ? Elenco.todos.first { estado(de: $0.nivel) == .espera }?.nivel : nil
        return dibujo(sinEstandarte: ondea)
            .frame(height: Self.alto)
            .overlay(alignment: .topLeading) {
                if let ondea, let i = Elenco.todos.firstIndex(where: { $0.nivel == ondea }) {
                    GeometryReader { geo in
                        let origen = Self.estandarte(deTorre: i, ancho: geo.size.width.rounded(.down))
                        EstandarteVivo()
                            .frame(width: VistaEstandarte.tamano.width, height: VistaEstandarte.tamano.height)
                            .offset(x: origen.x - VistaEstandarte.origen.x, y: origen.y - VistaEstandarte.origen.y)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .overlay {
                // Una zona para tocar por torre.
                HStack(spacing: 0) {
                    ForEach(Elenco.todos) { r in
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { modelo.elegido = r.nivel }
                            .help("\(r.nombre), \(r.quien)")
                            .accessibilityLabel("Torre de \(r.nombre)")
                            .accessibilityAddTraits(.isButton)
                            .marcado("Torre \(r.nivel)")
                    }
                }
            }
    }

    /// Cómo está la torre de un rival.
    private enum Estado { case vencida, espera, cerrada }

    private func estado(de nivel: Int) -> Estado {
        if modelo.perfil.vencidos.contains(nivel) { return .vencida }
        return modelo.abierto(nivel) ? .espera : .cerrada
    }

    /// El centro de la torre de ese lugar (de 0 a 7) en una muralla de ese ancho.
    private static func centro(deTorre i: Int, ancho: CGFloat) -> CGFloat {
        ((CGFloat(i) + 0.5) * ancho / CGFloat(Elenco.todos.count)).rounded()
    }

    /// Dónde nace el estandarte de esa torre: pegado al asta, un punto bajo su punta.
    static func estandarte(deTorre i: Int, ancho: CGFloat) -> CGPoint {
        CGPoint(x: centro(deTorre: i, ancho: ancho) + 1, y: suelo - alturas[i] - 21)
    }

    /// El dibujo del estandarte, desde donde nace. `onda` es 0 con la tela derecha, 1 con la punta arriba y 2 con la
    /// punta abajo: la cola sube o baja un píxel y el largo cambia, y con eso alcanza para que ondee.
    static func tela(desde p: CGPoint, onda: Int) -> CGPath {
        let largo: CGFloat = onda == 0 ? 16 : 15
        let dy: CGFloat = onda == 1 ? -1 : (onda == 2 ? 1 : 0)
        let tela = CGMutablePath()
        tela.move(to: p)
        tela.addLine(to: CGPoint(x: p.x + largo, y: p.y + dy))
        tela.addLine(to: CGPoint(x: p.x + largo - 5, y: p.y + 5 + dy))
        tela.addLine(to: CGPoint(x: p.x + largo, y: p.y + 10 + dy))
        tela.addLine(to: CGPoint(x: p.x, y: p.y + 10))
        tela.closeSubpath()
        return tela
    }

    /// La muralla entera. El estandarte de la torre `sinEstandarte` no se dibuja aquí: va aparte, ondeando.
    private func dibujo(sinEstandarte: Int?) -> some View {
        let elegido = modelo.elegido
        let propio = Diseno.color(modelo.jugador.colorRopa)
        let estados = Elenco.todos.map { estado(de: $0.nivel) }
        return Canvas { ctx, tamano in
            let ancho = tamano.width.rounded(.down)
            let tinta = GraphicsContext.Shading.color(Diseno.tinta)
            let blanco = GraphicsContext.Shading.color(.white)
            let sombra = GraphicsContext.Shading.color(Diseno.linea)
            let ladrillo = GraphicsContext.Shading.color(Diseno.apagado)
            let filo = StrokeStyle(lineWidth: 2, lineJoin: .miter)

            // El muro, de lado a lado, con sus almenas: una sola silueta.
            let techo = Self.suelo - 20, almena: CGFloat = 5, paso: CGFloat = 8
            var muro = Path()
            muro.move(to: CGPoint(x: 1, y: Self.suelo))
            muro.addLine(to: CGPoint(x: 1, y: techo - almena))
            var x: CGFloat = 1
            var arriba = true
            while x < ancho - 1 {
                let hasta = min(ancho - 1, x + paso)
                muro.addLine(to: CGPoint(x: hasta, y: arriba ? techo - almena : techo))
                if hasta < ancho - 1 { muro.addLine(to: CGPoint(x: hasta, y: arriba ? techo : techo - almena)) }
                x = hasta
                arriba.toggle()
            }
            muro.addLine(to: CGPoint(x: ancho - 1, y: Self.suelo))
            muro.closeSubpath()
            ctx.fill(muro, with: blanco)
            ctx.stroke(muro, with: tinta, style: filo)
            // Unos pocos ladrillos, apenas insinuados.
            for (i, bx) in stride(from: CGFloat(22), to: ancho - 20, by: 46).enumerated() {
                ctx.fill(Path(CGRect(x: bx.rounded(), y: techo + (i % 2 == 0 ? 6 : 11), width: 7, height: 1)), with: ladrillo)
            }

            // El portón, al medio.
            let medio = (ancho / 2).rounded()
            var porton = Path()
            porton.move(to: CGPoint(x: medio - 8, y: Self.suelo))
            porton.addLine(to: CGPoint(x: medio - 8, y: Self.suelo - 9))
            porton.addArc(center: CGPoint(x: medio, y: Self.suelo - 9), radius: 8, startAngle: .degrees(180), endAngle: .degrees(0),
                          clockwise: false)
            porton.addLine(to: CGPoint(x: medio + 8, y: Self.suelo))
            porton.closeSubpath()
            ctx.fill(porton, with: tinta)

            for (i, rival) in Elenco.todos.enumerated() {
                let centro = Self.centro(deTorre: i, ancho: ancho)
                let x0 = centro - Self.anchoTorre / 2
                let cima = Self.suelo - Self.alturas[i]

                // El cuerpo de la torre, con la cara derecha en sombra.
                let cuerpo = CGRect(x: x0, y: cima + 10, width: Self.anchoTorre, height: Self.alturas[i] - 10)
                ctx.fill(Path(cuerpo), with: blanco)
                ctx.fill(Path(CGRect(x: cuerpo.maxX - 9, y: cuerpo.minY, width: 8, height: cuerpo.height)), with: sombra)
                ctx.stroke(Path(cuerpo), with: tinta, style: filo)
                for (n, dy) in [18, 25, 32].enumerated() where cuerpo.minY + CGFloat(dy) < Self.suelo - 6 {
                    ctx.fill(Path(CGRect(x: x0 + (n % 2 == 0 ? 5 : 11), y: cuerpo.minY + CGFloat(dy), width: 6, height: 1)), with: ladrillo)
                }
                // La ventana: angosta, con el arco arriba.
                ctx.fill(Path(roundedRect: CGRect(x: centro - 2, y: cuerpo.minY + 6, width: 4, height: 9),
                              cornerSize: CGSize(width: 2, height: 2)), with: tinta)

                // La corona de la torre: más ancha que el cuerpo, con tres almenas.
                let c0 = x0 - 3, cAncho = Self.anchoTorre + 6
                var corona = Path()
                corona.move(to: CGPoint(x: c0, y: cima + 11))
                corona.addLine(to: CGPoint(x: c0, y: cima))
                for k in 0..<3 {
                    let a = c0 + CGFloat(k) * 14
                    corona.addLine(to: CGPoint(x: a + 8, y: cima))
                    if k < 2 {
                        corona.addLine(to: CGPoint(x: a + 8, y: cima + 5))
                        corona.addLine(to: CGPoint(x: a + 14, y: cima + 5))
                        corona.addLine(to: CGPoint(x: a + 14, y: cima))
                    }
                }
                corona.addLine(to: CGPoint(x: c0 + cAncho, y: cima + 11))
                corona.closeSubpath()
                ctx.fill(corona, with: blanco)
                ctx.fill(Path(CGRect(x: c0 + cAncho - 9, y: cima + 6, width: 8, height: 4)), with: sombra)
                ctx.stroke(corona, with: tinta, style: filo)

                // El asta y el estandarte.
                let asta = CGRect(x: centro - 1, y: cima - 22, width: 2, height: 22)
                ctx.fill(Path(asta), with: tinta)
                let color: Color
                switch estados[i] {
                case .vencida: color = propio
                case .espera: color = Diseno.rojo
                case .cerrada: color = Diseno.apagado
                }
                if rival.nivel != sinEstandarte {
                    let bandera = Path(Self.tela(desde: Self.estandarte(deTorre: i, ancho: ancho), onda: 0))
                    ctx.fill(bandera, with: .color(color))
                    ctx.stroke(bandera, with: tinta, style: filo)
                }

                // La torre del rival elegido lleva una marca debajo.
                if rival.nivel == elegido {
                    var marca = Path()
                    marca.move(to: CGPoint(x: centro, y: Self.suelo + 4))
                    marca.addLine(to: CGPoint(x: centro + 5, y: Self.suelo + 10))
                    marca.addLine(to: CGPoint(x: centro - 5, y: Self.suelo + 10))
                    marca.closeSubpath()
                    ctx.fill(marca, with: tinta)
                }
            }

            // El suelo, de punta a punta.
            ctx.fill(Path(CGRect(x: 0, y: Self.suelo, width: ancho, height: 2)), with: tinta)
        }
        .accessibilityHidden(true)
    }
}

/// El estandarte rojo del rival que espera, ondeando.
struct EstandarteVivo: NSViewRepresentable {
    func makeNSView(context: Context) -> VistaEstandarte { VistaEstandarte() }
    func updateNSView(_ vista: VistaEstandarte, context: Context) {}
}

/// Una capa con la tela del estandarte, que el sistema cambia entre sus tres dibujos: derecha, punta arriba, derecha,
/// punta abajo. La app no redibuja nada mientras ondea.
final class VistaEstandarte: NSView {
    /// El tamaño de la vista y dónde nace la tela dentro de ella: deja lugar al contorno y a la punta que sube y baja.
    static let tamano = CGSize(width: 20, height: 16)
    static let origen = CGPoint(x: 2, y: 3)
    /// Cuánto dura cada dibujo.
    private static let paso = 0.42

    private let tela = CAShapeLayer()

    override var isFlipped: Bool { true }

    init() {
        super.init(frame: NSRect(origin: .zero, size: Self.tamano))
        wantsLayer = true
        tela.fillColor = NSColor(Diseno.rojo).cgColor
        tela.strokeColor = NSColor(Diseno.tinta).cgColor
        tela.lineWidth = 2
        tela.lineJoin = .miter
        tela.path = VistaMuralla.tela(desde: Self.origen, onda: 0)
        // Sin esto la capa cambiaría de dibujo con un fundido.
        tela.actions = ["path": NSNull()]
        layer?.addSublayer(tela)
    }

    required init?(coder: NSCoder) { fatalError("no se arma desde un archivo") }

    override func layout() {
        super.layout()
        tela.frame = bounds
    }

    /// Los clics la atraviesan: debajo está la zona de su torre.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// La animación se pone cada vez que la vista entra a una ventana: al salir de ella, el sistema la quita.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        tela.removeAnimation(forKey: "onda")
        guard window != nil else { return }
        let onda = CAKeyframeAnimation(keyPath: "path")
        onda.values = [0, 1, 0, 2].map { VistaMuralla.tela(desde: Self.origen, onda: $0) }
        onda.calculationMode = .discrete
        onda.duration = Self.paso * 4
        onda.repeatCount = .infinity
        tela.add(onda, forKey: "onda")
    }
}
