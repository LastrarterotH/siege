import SwiftUI

// Lo que se celebra un momento: las chispas de una captura con los puntos que suben, y el papel picado de una victoria.
// Todo es breve y no tapa el juego: una captura no se festeja más que una buena jugada.

/// Las chispas sobre la casilla donde pasó algo: saltan hacia afuera y se apagan. Si la jugada dio puntos,
/// suben desde ahí. Las de quien juega son estrellitas doradas; las del rival, puntos grises.
struct VistaChispa: View {
    let chispa: Chispa
    let centro: CGPoint
    let paso: CGFloat
    var fija = false

    /// Los momentos de la celebración. El último solo espera: la chispa se retira antes de que el ciclo vuelva a empezar.
    private enum Momento: CaseIterable { case inicio, afuera, fin, espera }

    private static let cantidad = 6

    var body: some View {
        Group {
            if fija {
                dibujo(.afuera)
            } else {
                PhaseAnimator(Momento.allCases) { momento in
                    dibujo(momento)
                } animation: { momento in
                    switch momento {
                    case .inicio: return .linear(duration: 0.01)
                    case .afuera: return .spring(response: 0.3, dampingFraction: 0.62)
                    case .fin: return .easeIn(duration: 0.4).delay(0.22)
                    case .espera: return .linear(duration: 10)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func dibujo(_ momento: Momento) -> some View {
        let lejos: CGFloat = momento == .inicio ? 0.12 : (momento == .afuera ? 0.6 : 0.74)
        let visible: Double = momento == .inicio || momento == .afuera ? 1 : 0
        let escala: CGFloat = momento == .inicio ? 0.3 : (momento == .afuera ? 1 : 0.5)
        return ZStack {
            if chispa.captura {
                ForEach(0..<Self.cantidad, id: \.self) { i in
                    let angulo = CGFloat(i) / CGFloat(Self.cantidad) * 2 * .pi - .pi / 2 + 0.3
                    particula
                        .scaleEffect(escala)
                        .opacity(visible)
                        .position(x: (centro.x + cos(angulo) * paso * lejos).rounded(),
                                  y: (centro.y + sin(angulo) * paso * lejos).rounded())
                }
            }
            if chispa.puntos > 0 {
                // Los puntos suben desde la casilla; en la fila de arriba bajan, para no salirse del tablero.
                let haciaArriba = centro.y > paso * 1.2
                let salto = paso * (momento == .inicio ? 0.1 : (momento == .afuera ? 0.62 : 0.8))
                Puntaje(puntos: chispa.puntos, tamano: 13, signo: true)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().strokeBorder(Diseno.tinta, lineWidth: Diseno.filoElegido))
                    .scaleEffect(momento == .inicio ? 0.6 : 1)
                    .opacity(visible)
                    .position(x: min(max(centro.x, 34), paso * 8 - 34).rounded(),
                              y: (centro.y + (haciaArriba ? -salto : salto)).rounded())
            }
        }
    }

    @ViewBuilder private var particula: some View {
        if chispa.propia {
            Estrella(tamano: 11, filo: 1)
        } else {
            Circle().fill(Diseno.gris2).frame(width: 6, height: 6)
        }
    }
}

/// Papel picado que cae sobre el tablero cuando se gana: unos segundos, en los colores de la casa.
struct PapelPicado: View {
    /// El color de la polera de quien juega: su papel también cae.
    var propio: Color = Diseno.rojo
    var fija = false

    private static let duracion = 3.2
    private static let cantidad = 46
    @State private var inicio = Date()
    @State private var terminado = false

    var body: some View {
        Group {
            if fija {
                Canvas { ctx, tamano in dibujar(&ctx, tamano: tamano, t: 1.15) }
            } else if !terminado {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { linea in
                    Canvas { ctx, tamano in dibujar(&ctx, tamano: tamano, t: linea.date.timeIntervalSince(inicio)) }
                }
                .task {
                    try? await Task.sleep(for: .seconds(Self.duracion))
                    terminado = true
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Un número entre 0 y 1 que sale siempre igual para el mismo papel y el mismo uso.
    private static func azar(_ i: Int, _ uso: Int) -> Double {
        var x = UInt64(i &* 7919 &+ uso &* 104_729 &+ 12345)
        x = (x ^ (x >> 15)) &* 0x2C1B_3C6D
        x = (x ^ (x >> 12)) &* 0x297A_2D39
        x ^= x >> 15
        return Double(x % 10_000) / 10_000
    }

    private func dibujar(_ ctx: inout GraphicsContext, tamano: CGSize, t: Double) {
        let colores: [Color] = [Diseno.rojo, Diseno.oro, Diseno.tinta, Diseno.gris2, propio]
        // Al final se van apagando todos juntos.
        let apagado = max(0, min(1, (Self.duracion - t) / 0.6))
        for i in 0..<Self.cantidad {
            let espera = Self.azar(i, 1) * 0.7
            let vida = t - espera
            guard vida > 0 else { continue }
            let rapidez = 150 + Self.azar(i, 2) * 170
            let x = Self.azar(i, 3) * tamano.width + sin(vida * (2 + Self.azar(i, 4) * 3) + Double(i)) * 14
            let y = -14 + vida * rapidez + vida * vida * 40
            guard y < tamano.height + 14 else { continue }
            let giro = vida * (3 + Self.azar(i, 5) * 5) + Double(i)
            let ancho = 5 + Self.azar(i, 6) * 3, alto = 9 + Self.azar(i, 7) * 4
            var papel = ctx
            papel.opacity = apagado
            papel.translateBy(x: x, y: y)
            papel.rotate(by: .radians(giro))
            // Al girar se ve de canto: el ancho se achica y vuelve.
            papel.scaleBy(x: max(0.25, abs(cos(giro * 1.3))), y: 1)
            papel.fill(Path(CGRect(x: -ancho / 2, y: -alto / 2, width: ancho, height: alto)), with: .color(colores[i % colores.count]))
        }
    }
}
