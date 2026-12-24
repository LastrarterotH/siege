import SwiftUI

/// El retrato de un personaje sobre su círculo de color. Parpadea de vez en cuando y da un saltito cuando cambia de cara.
struct Retrato: View {
    let personaje: Personaje
    var gesto: Gesto = .tranquilo
    var fondo: UInt32
    /// Un rival que todavía no se puede enfrentar, o una prenda que todavía no se gana: se ve en blanco y negro.
    var apagado = false
    /// En las muestras dibujadas no hay tiempo: no parpadea.
    var vivo = true
    /// Mayor que 1: un primer plano de la cara, para las opciones chicas.
    var acercar: CGFloat = 1
    /// Sin círculo detrás: el primer plano llena toda la caja, que le pone el fondo y lo recorta con su forma.
    /// El número dice qué altura del dibujo, de 0 a 100, queda al medio.
    var ficha: CGFloat?

    @State private var parpadeo = false

    var body: some View {
        Canvas { ctx, tamano in
            ctx.withCGContext { cg in
                let caja = CGRect(origin: .zero, size: tamano)
                if let ficha {
                    DibujoPersonajes.ficha(personaje, gesto: gesto, acercar: acercar, centro: ficha, en: cg, caja: caja)
                } else {
                    DibujoPersonajes.retrato(personaje, gesto: gesto, parpadeo: parpadeo, fondo: fondo, acercar: acercar, en: cg,
                                             caja: caja)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        // En blanco y negro, con el trazo entero: aclararlo además lo dejaba como una mancha gris.
        .grayscale(apagado ? 1 : 0)
        .phaseAnimator([false, true], trigger: gesto) { vista, arriba in
            vista.scaleEffect(arriba ? 1.07 : 1, anchor: .bottom)
        } animation: { _ in .spring(response: 0.22, dampingFraction: 0.5) }
        .task(id: vivo) {
            guard vivo else { return }
            // Cada personaje parpadea a su ritmo, para que no lo hagan todos a la vez.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 2.4...5.2)))
                parpadeo = true
                try? await Task.sleep(for: .seconds(0.13))
                parpadeo = false
            }
        }
        .accessibilityHidden(true)
    }
}

/// El globo con lo que dice un personaje. Ocupa siempre su lugar, hable o no: lo de alrededor no salta.
struct Globo: View {
    enum Cola { case arriba, abajo }

    let texto: String
    /// Hacia dónde apunta la cola: hacia el retrato de quien habla.
    var cola: Cola = .arriba
    /// A cuántos puntos del borde izquierdo sale la cola.
    var colaEn: CGFloat = 34
    var alto: CGFloat = 54

    private static let colaAlto: CGFloat = 7

    var body: some View {
        let forma = FormaGlobo(cola: cola, colaEn: colaEn, colaAlto: Self.colaAlto)
        Text(texto.isEmpty ? " " : texto)
            .font(Diseno.letra(12.5, .medium))
            .foregroundStyle(Diseno.tinta)
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 11)
            .padding(.top, cola == .arriba ? Self.colaAlto : 0)
            .padding(.bottom, cola == .abajo ? Self.colaAlto : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: alto)
            .background(forma.fill(Color.white))
            .overlay(forma.strokeBorder(Diseno.tinta, style: StrokeStyle(lineWidth: Diseno.filoElegido, lineJoin: .round)))
            .opacity(texto.isEmpty ? 0 : 1)
            .animation(.easeOut(duration: 0.15), value: texto)
            .accessibilityHidden(texto.isEmpty)
    }
}

/// Un rectángulo redondeado con una cola triangular arriba o abajo.
private struct FormaGlobo: InsettableShape {
    let cola: Globo.Cola
    let colaEn: CGFloat
    let colaAlto: CGFloat
    /// Cuánto se mete hacia adentro: deja dibujar el borde por dentro de la forma, sobre píxeles enteros.
    var margen: CGFloat = 0

    func inset(by cantidad: CGFloat) -> FormaGlobo {
        var f = self
        f.margen += cantidad
        return f
    }

    func path(in entero: CGRect) -> Path {
        let rect = entero.insetBy(dx: margen, dy: margen)
        let r: CGFloat = max(0, 11 - margen), medio: CGFloat = 6
        let arriba = rect.minY + (cola == .arriba ? colaAlto : 0)
        let abajo = rect.maxY - (cola == .abajo ? colaAlto : 0)
        let x = min(max(rect.minX + colaEn, rect.minX + r + medio), rect.maxX - r - medio)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: arriba))
        if cola == .arriba {
            p.addLine(to: CGPoint(x: x - medio, y: arriba))
            p.addLine(to: CGPoint(x: x - medio * 0.4, y: rect.minY))
            p.addLine(to: CGPoint(x: x + medio, y: arriba))
        }
        p.addLine(to: CGPoint(x: rect.maxX - r, y: arriba))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: arriba + r), control: CGPoint(x: rect.maxX, y: arriba))
        p.addLine(to: CGPoint(x: rect.maxX, y: abajo - r))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - r, y: abajo), control: CGPoint(x: rect.maxX, y: abajo))
        if cola == .abajo {
            p.addLine(to: CGPoint(x: x + medio, y: abajo))
            p.addLine(to: CGPoint(x: x - medio * 0.4, y: rect.maxY))
            p.addLine(to: CGPoint(x: x - medio, y: abajo))
        }
        p.addLine(to: CGPoint(x: rect.minX + r, y: abajo))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: abajo - r), control: CGPoint(x: rect.minX, y: abajo))
        p.addLine(to: CGPoint(x: rect.minX, y: arriba + r))
        p.addQuadCurve(to: CGPoint(x: rect.minX + r, y: arriba), control: CGPoint(x: rect.minX, y: arriba))
        p.closeSubpath()
        return p
    }
}

/// La estrella de los puntos y de los retos: dorada, con el contorno de tinta de los personajes.
struct Estrella: View {
    var tamano: CGFloat = 14
    var apagada = false
    /// La que todavía no se gana: blanca, con el contorno gris.
    var hueca = false
    /// El grosor del contorno. Sin dato, sale del tamaño; las estrellas de los retos lo piden en píxeles enteros.
    var filo: CGFloat?

    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            let c = CGPoint(x: size.width / 2, y: size.height / 2 + size.height * 0.03), r = size.width * 0.46
            for i in 0..<10 {
                let radio = i % 2 == 0 ? r : r * 0.46
                let a = CGFloat(i) * .pi / 5 - .pi / 2
                let punto = CGPoint(x: c.x + cos(a) * radio, y: c.y + sin(a) * radio)
                if i == 0 { p.move(to: punto) } else { p.addLine(to: punto) }
            }
            p.closeSubpath()
            ctx.fill(p, with: .color(hueca ? Color.white : (apagada ? Diseno.apagado : Diseno.oro)))
            ctx.stroke(p, with: .color(hueca || apagada ? Diseno.gris2 : Diseno.tinta),
                       style: StrokeStyle(lineWidth: filo ?? max(1, size.width * 0.09), lineJoin: .round))
        }
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }
}

/// Un reto con su estrella: dorada si ya se ganó, hueca si falta. Tocarlo hace que el personaje diga por qué conviene.
struct FilaReto: View {
    let reto: Reto
    /// Cómo va en la partida. En el castillo, donde no hay partida, va pendiente.
    var estado: EstadoReto = .pendiente
    /// La estrella ya estaba ganada de antes.
    var teniaEstrella = false
    /// Su pista está a la vista.
    var elegido = false
    var alto: CGFloat = 26
    var vivo = true
    var accion: (() -> Void)?
    @State private var encima = false
    /// Cuántas veces saltó la estrella: una por cada vez que el reto pasa a estar logrado.
    @State private var saltos = 0

    private var logrado: Bool { estado == .logrado }

    var body: some View {
        Group {
            if let accion {
                Button(action: accion) { fila }
                    .buttonStyle(.plain)
                    .onHover { encima = $0 }
            } else {
                fila
            }
        }
        .padding(.horizontal, -5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(reto.texto). \(descripcion)")
        .marcado("Reto \(reto.id)")
    }

    private var fila: some View {
        let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return HStack(spacing: 7) {
            Estrella(tamano: 16, hueca: !(logrado || teniaEstrella), filo: 1)
                .phaseAnimator([false, true], trigger: saltos) { vista, arriba in
                    vista.scaleEffect(arriba ? 1.7 : 1)
                } animation: { _ in .spring(response: 0.28, dampingFraction: 0.45) }
                // Salta al lograrse una estrella nueva. Si deja de estar logrado (se deshizo la jugada, empezó otra
                // partida) o si la estrella ya se tenía, no salta.
                .onChange(of: logrado) { _, ahora in
                    if ahora && vivo && !teniaEstrella { saltos += 1 }
                }
            Text(reto.texto)
                .font(Diseno.letra(12.5, logrado ? .semibold : .medium))
                .foregroundStyle(color)
                .strikethrough(estado == .fallado && !teniaEstrella, color: Diseno.gris2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity)
        .frame(height: alto)
        .background(forma.fill(elegido ? Diseno.suave : (encima && accion != nil ? Diseno.hover : Color.white)))
        .contentShape(forma)
    }

    /// Lo logrado en esta partida va en tinta; lo que ya se tenía, en gris; lo que ya no se puede, tachado.
    private var color: Color {
        if logrado { return Diseno.tinta }
        if teniaEstrella { return Diseno.gris }
        return estado == .fallado ? Diseno.gris2 : Diseno.tinta
    }

    private var descripcion: String {
        if logrado { return "Logrado" }
        if teniaEstrella { return "Ya tienes esta estrella" }
        return estado == .fallado ? "En esta partida ya no se puede" : "Por lograr"
    }
}

/// Las tres estrellas de un rival, en fila: cuántas se le han ganado.
struct TresEstrellas: View {
    let ganadas: Int
    var tamano: CGFloat = 14
    var hueco: CGFloat = 4
    var filo: CGFloat = 1

    var body: some View {
        HStack(spacing: hueco) {
            ForEach(0..<3, id: \.self) { i in
                Estrella(tamano: tamano, hueca: i >= ganadas, filo: filo)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ganadas) de 3 estrellas")
    }
}

/// Una cantidad de puntos: la estrella y el número.
struct Puntaje: View {
    let puntos: Int
    var tamano: CGFloat = 15
    /// No alcanza: se ve en gris.
    var apagado = false
    var signo = false

    var body: some View {
        HStack(spacing: tamano * 0.28) {
            Estrella(tamano: tamano * 1.05, apagada: apagado)
            Text((signo ? "+" : "") + String(puntos))
                .font(Diseno.letra(tamano, .bold).monospacedDigit())
                .foregroundStyle(apagado ? Diseno.gris2 : Diseno.tinta)
                .contentTransition(.numericText())
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(puntos) puntos")
    }
}

// MARK: Dónde quedó cada botón

/// Dónde quedó cada control con nombre. Lo usa el ensayo con clics (`Siege --gestos`) para apuntarle a un botón
/// de verdad: así se comprueba que el clic llega, sin depender de los permisos de accesibilidad.
struct ClaveMarcos: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, nuevo in nuevo }
    }
}

extension View {
    /// Anota dónde queda esta vista, con un nombre para encontrarla desde el ensayo.
    func marcado(_ nombre: String) -> some View {
        anchorPreference(key: ClaveMarcos.self, value: .bounds) { [nombre: $0] }
    }
}
