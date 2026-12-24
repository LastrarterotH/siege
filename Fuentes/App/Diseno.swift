import SwiftUI
import AppKit

/// Colores, letra y medidas en un solo lugar. Es el estilo de la suite (Seer, Scour, Soothe): blanco, tinta y grises,
/// líneas finas, SF Pro y un solo rojo, reservado para la acción principal, el punto de la marca y el aviso de jaque.
enum Diseno {
    static let tinta = Color(red: 0x11 / 255, green: 0x11 / 255, blue: 0x13 / 255)
    static let gris = Color(red: 0x6E / 255, green: 0x6E / 255, blue: 0x73 / 255)
    static let gris2 = Color(red: 0xA1 / 255, green: 0xA1 / 255, blue: 0xA6 / 255)
    static let linea = Color(red: 0xE5 / 255, green: 0xE5 / 255, blue: 0xEA / 255)
    static let suave = Color(red: 0xF5 / 255, green: 0xF5 / 255, blue: 0xF7 / 255)
    static let hover = Color(red: 0xEF / 255, green: 0xEF / 255, blue: 0xF2 / 255)
    static let rojo = Color(red: 0xE5 / 255, green: 0x28 / 255, blue: 0x1F / 255)
    static let apagado = Color(red: 0xD9 / 255, green: 0xD9 / 255, blue: 0xDE / 255)
    /// El dorado de las estrellas de puntos: el mismo de las coronas de los personajes.
    static let oro = Color(red: 0xFF / 255, green: 0xC4 / 255, blue: 0x3D / 255)

    /// Un color de los personajes, dado como en su dibujo.
    static func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    /// Las casillas del tablero.
    static let casillaClara = Color(red: 0xF7 / 255, green: 0xF7 / 255, blue: 0xF9 / 255)
    static let casillaOscura = Color(red: 0xC9 / 255, green: 0xC9 / 255, blue: 0xD0 / 255)

    /// Las marcas del tablero son casillas pintadas enteras, nunca líneas encima: la última jugada, la pieza elegida
    /// y el rey en jaque. Cada una tiene su tono para la casilla clara y para la oscura.
    static let jugadaClara = Color(red: 0xFB / 255, green: 0xEC / 255, blue: 0xB4 / 255)
    static let jugadaOscura = Color(red: 0xE6 / 255, green: 0xCD / 255, blue: 0x7C / 255)
    static let elegidaClara = Color(red: 0xFF / 255, green: 0xD9 / 255, blue: 0x66 / 255)
    static let elegidaOscura = Color(red: 0xF3 / 255, green: 0xC0 / 255, blue: 0x38 / 255)
    /// A dónde puede ir la pieza elegida: un punto, o las esquinas de la casilla si ahí hay algo que capturar.
    static let destino = tinta.opacity(0.2)
    static let captura = tinta.opacity(0.34)

    static let radio: CGFloat = 10
    /// El grosor de una línea fina y el del marco de lo que está elegido. Son píxeles enteros: en una pantalla de un
    /// píxel por punto, una línea de un píxel y medio sale negra de un lado y gris del otro.
    static let filo: CGFloat = 1
    static let filoElegido: CGFloat = 2

    /// Cómo se desliza una pieza de una casilla a otra.
    static let deslizar = Animation.easeInOut(duration: 0.2)
    /// Cómo se pasa de una parte del juego a otra.
    static let cambio = Animation.easeInOut(duration: 0.18)

    /// Letra del sistema (SF Pro).
    static func letra(_ tamano: CGFloat, _ peso: Font.Weight = .regular) -> Font {
        .system(size: tamano, weight: peso)
    }

    static func espaciado(_ em: CGFloat, _ tamano: CGFloat) -> CGFloat { em * tamano }
}

/// El logotipo: el nombre en negrita con el punto rojo sobre la línea base.
struct Logotipo: View {
    var tamano: CGFloat
    var texto: String = Marca.nombre
    var espaciado: CGFloat = -0.04

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: tamano * 0.05) {
            Text(texto)
                .font(Diseno.letra(tamano, .bold))
                .tracking(Diseno.espaciado(espaciado, tamano))
            Circle()
                .fill(Diseno.rojo)
                .frame(width: tamano * 0.19, height: tamano * 0.19)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
        }
        .foregroundStyle(Diseno.tinta)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(texto)
    }
}

/// Rótulo chico gris sobre un grupo de controles.
struct Rotulo: View {
    var texto: String
    var body: some View {
        Text(texto).font(Diseno.letra(11.5)).foregroundStyle(Diseno.gris)
    }
}

/// Línea fina que separa los grupos del panel.
struct Filete: View {
    var body: some View { Rectangle().fill(Diseno.linea).frame(height: 1) }
}

/// Una pieza dibujada. Las blancas van en blanco con contorno de tinta; las negras, en tinta.
struct VistaPieza: View {
    var pieza: Pieza

    var body: some View {
        Canvas { ctx, tamano in
            let figura = DibujoPiezas.figura(pieza.tipo)
            ctx.scaleBy(x: tamano.width / 100, y: tamano.height / 100)
            let redondo = StrokeStyle(lineWidth: DibujoPiezas.contorno * 2, lineCap: .round, lineJoin: .round)
            // El contorno va por debajo con el doble de grosor y el relleno lo tapa por dentro: una sola silueta.
            for parte in figura.partes { ctx.stroke(Path(parte), with: .color(Diseno.tinta), style: redondo) }
            let relleno: Color = pieza.bando == .blancas ? .white : Diseno.tinta
            for parte in figura.partes { ctx.fill(Path(parte), with: .color(relleno)) }
            ctx.stroke(Path(figura.detalles), with: .color(pieza.bando == .blancas ? Diseno.tinta : .white),
                       style: StrokeStyle(lineWidth: DibujoPiezas.lineaDetalle, lineCap: .round, lineJoin: .round))
        }
        .accessibilityLabel("\(pieza.tipo.nombre) \(pieza.bando == .blancas ? "blanco" : "negro")")
    }
}

/// Íconos de los botones. Son los símbolos del sistema, que están hechos para leerse en chico junto a la letra;
/// la torre no existe entre ellos y va dibujada aparte.
enum Glifo {
    /// Triángulo de empezar.
    case jugar
    /// Flecha que vuelve atrás.
    case deshacer
    case alerta
    /// Una torre: el castillo.
    case castillo
    case candado
    /// Un visto: hecho, vencido.
    case listo
    /// Flecha hacia la derecha: lo que sigue.
    case flecha
    /// Una lupa: mirar de cerca, repasar.
    case lupa
    /// Una equis: cerrar.
    case cerrar
    /// Las puntas de flecha para ir a la jugada anterior y a la siguiente.
    case anterior, siguiente

    fileprivate var simbolo: String {
        switch self {
        case .jugar: return "play.fill"
        case .deshacer: return "arrow.uturn.backward"
        case .alerta: return "exclamationmark.triangle"
        case .castillo: return ""
        case .candado: return "lock.fill"
        case .listo: return "checkmark"
        case .flecha: return "arrow.right"
        case .lupa: return "magnifyingglass"
        case .cerrar: return "xmark"
        case .anterior: return "chevron.left"
        case .siguiente: return "chevron.right"
        }
    }
}

struct Icono: View {
    var glifo: Glifo
    var tamano: CGFloat = 14

    var body: some View {
        Group {
            if glifo == .castillo {
                Torre()
            } else {
                Image(systemName: glifo.simbolo)
                    .font(.system(size: (tamano * 0.82).rounded(), weight: glifo == .listo ? .bold : .semibold))
                    .frame(width: tamano, height: tamano)
            }
        }
        .accessibilityHidden(true)
    }
}

/// La torre del castillo: una silueta llena en una caja de 15 × 15, con todos sus bordes en puntos enteros.
/// Así sale nítida también en un monitor de un píxel por punto, donde un trazo fino a esta escala se emborrona.
struct Torre: View {
    static let lado: CGFloat = 15

    var body: some View {
        Canvas { ctx, _ in
            var p = Path()
            // Tres almenas, la cornisa, el cuerpo y la base.
            for x in [1, 6, 11] as [CGFloat] { p.addRect(CGRect(x: x, y: 2, width: 3, height: 3)) }
            p.addRect(CGRect(x: 1, y: 5, width: 13, height: 2))
            p.addRect(CGRect(x: 3, y: 7, width: 9, height: 5))
            p.addRect(CGRect(x: 1, y: 12, width: 13, height: 2))
            ctx.fill(p, with: .foreground)
        }
        .frame(width: Self.lado, height: Self.lado)
    }
}

/// Botón del panel: contorno fino y texto en tinta; el principal va relleno de rojo con texto blanco.
struct EstiloBoton: ButtonStyle {
    var principal = false

    func makeBody(configuration: Configuration) -> some View {
        Cuerpo(configuration: configuration, principal: principal)
    }

    private struct Cuerpo: View {
        let configuration: Configuration
        let principal: Bool
        @Environment(\.isEnabled) private var activo
        @State private var encima = false

        var body: some View {
            let forma = RoundedRectangle(cornerRadius: 8, style: .continuous)
            configuration.label
                .font(Diseno.letra(13, .medium))
                .foregroundStyle(principal ? Color.white : (activo ? Diseno.tinta : Diseno.gris2))
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(forma.fill(fondo))
                .overlay(forma.strokeBorder(principal ? Color.clear : Diseno.linea, lineWidth: Diseno.filo))
                .opacity(configuration.isPressed ? 0.75 : 1)
                .contentShape(forma)
                .onHover { encima = $0 }
        }

        private var fondo: Color {
            if principal { return Diseno.rojo }
            return encima && activo ? Diseno.hover : Color.white
        }
    }
}
