import AppKit
import SwiftUI

// El repaso de una partida terminada: el tablero vuelve a cada jugada, con su insignia y, si había algo mejor,
// una flecha que lo muestra; el panel cuenta cuántas jugadas hubo de cada tipo, quién iba ganando y qué pasó en esta.

extension Diseno {
    /// Las casillas de una jugada que fue un error, en el tono de la casilla clara y de la oscura.
    static let errorClara = Color(red: 0xF6 / 255, green: 0xC4 / 255, blue: 0xC0 / 255)
    static let errorOscura = Color(red: 0xDD / 255, green: 0x93 / 255, blue: 0x90 / 255)
}

extension Calidad {
    /// La cara que pone quien hizo la jugada.
    var gesto: Gesto {
        switch self {
        case .genial: return .festejando
        case .mejor: return .contento
        case .buena: return .tranquilo
        case .regular: return .pensando
        case .error: return .preocupado
        case .grave: return .asustado
        }
    }
}

/// La insignia de una jugada: un disco con su signo. Las buenas van en tinta, la genial en dorado y los errores en rojo;
/// las más fuertes van llenas y las más suaves, solo con el borde.
struct Insignia: View {
    let calidad: Calidad
    var lado: CGFloat = 22

    var body: some View {
        ZStack {
            Circle().fill(fondo)
            if let borde { Circle().strokeBorder(borde, lineWidth: Diseno.filoElegido) }
            signo.foregroundStyle(color)
        }
        .frame(width: lado, height: lado)
        .accessibilityLabel(calidad.nombre)
    }

    private var fondo: Color {
        switch calidad {
        case .genial: return Diseno.oro
        case .mejor: return Diseno.tinta
        case .buena, .error: return .white
        case .regular: return Diseno.gris
        case .grave: return Diseno.rojo
        }
    }

    private var borde: Color? {
        switch calidad {
        case .buena: return Diseno.tinta
        case .error: return Diseno.rojo
        default: return nil
        }
    }

    private var color: Color {
        switch calidad {
        case .genial, .buena: return Diseno.tinta
        case .error: return Diseno.rojo
        default: return .white
        }
    }

    @ViewBuilder private var signo: some View {
        switch calidad {
        case .mejor:
            Image(systemName: "star.fill").font(.system(size: (lado * 0.5).rounded(), weight: .bold))
        case .buena:
            Image(systemName: "checkmark").font(.system(size: (lado * 0.46).rounded(), weight: .heavy))
        case .genial:
            Text("!!").font(.system(size: (lado * 0.64).rounded(), weight: .heavy, design: .rounded))
        case .regular:
            Text("?!").font(.system(size: (lado * 0.58).rounded(), weight: .heavy, design: .rounded))
        case .error:
            Text("?").font(.system(size: (lado * 0.64).rounded(), weight: .heavy, design: .rounded))
        case .grave:
            Text("??").font(.system(size: (lado * 0.58).rounded(), weight: .heavy, design: .rounded))
        }
    }
}

/// El tablero del repaso. No se juega en él: muestra la partida jugada por jugada.
/// Las piezas no saltan de una posición a otra: se deslizan. Y lo que explica la jugada no aparece todo junto:
/// primero se hace la jugada, después sale su insignia y después, de a uno, los globos con sus flechas.
struct TableroRepaso: View {
    let repaso: Repaso
    /// La jugada que se mira.
    let indice: Int
    let abajo: Bando
    let lado: CGFloat
    /// En las muestras dibujadas no hay movimiento: todo está en su lugar desde el principio.
    let fija: Bool
    /// El letrero cuyo porqué está a la vista: su lugar entre los de la jugada.
    let explicada: Int?
    /// Lo que pasa al tocar un letrero, o el tablero fuera de ellos (nil).
    let alExplicar: (Int?) -> Void

    /// La posición que muestran las piezas: 0 es la del principio y cada jugada lleva a la siguiente.
    @State private var puesta: Int
    /// Cambia cada vez que el tablero salta lejos: las piezas de antes se funden con las de después en vez de cruzarse.
    @State private var corte = 0
    /// La jugada cuyas casillas están pintadas. nil mientras las piezas se acomodan.
    @State private var marcada: Int?
    /// Cuánto se ha mostrado de esa jugada: 0, solo sus casillas; 1, la insignia; de ahí en adelante, un globo más por paso.
    @State private var revelado: Int

    /// Lo que el tablero tiene a la vista, para que el ensayo de gestos lo pueda comprobar.
    struct Estado: Equatable {
        var puesta: Int
        var marcada: Int?
        var revelado: Int
    }

    /// Cómo se hace la jugada que se mira: más despacio que al jugar, para que se alcance a ver de dónde sale.
    private static let jugar = Animation.easeInOut(duration: 0.32)
    /// Un salto de una parte de la partida a otra se hace con calma. Las piezas no cruzan el tablero todas a la vez:
    /// la posición de antes se funde con la nueva, se queda quieta un momento para que se alcance a mirar, y recién
    /// entonces se hace la jugada, más despacio que de costumbre.
    private static let fundir = Animation.easeInOut(duration: 0.28)
    private static let jugarConCalma = Animation.easeInOut(duration: 0.55)
    /// Cómo sale una insignia, una flecha o un globo.
    private static let salir = Animation.spring(response: 0.3, dampingFraction: 0.7)
    /// Lo que se espera, en milésimas de segundo, a que termine cada paso antes del siguiente.
    private static let esperaMirar = 750, esperaJugar = 340, esperaJugarConCalma = 600, esperaInsignia = 280, esperaGlobo = 560

    init(repaso: Repaso, indice: Int, abajo: Bando, lado: CGFloat, fija: Bool = false, explicada: Int? = nil,
         alExplicar: @escaping (Int?) -> Void = { _ in }) {
        self.repaso = repaso
        self.indice = indice
        self.abajo = abajo
        self.lado = lado
        self.fija = fija
        self.explicada = explicada
        self.alExplicar = alExplicar
        // En vivo, el repaso se abre con la partida como terminó y de ahí las piezas vuelven a la jugada.
        let ultima = max(0, repaso.fichas.count - 1)
        _puesta = State(initialValue: fija ? min(indice + 1, ultima) : ultima)
        _marcada = State(initialValue: fija ? indice : nil)
        _revelado = State(initialValue: fija ? .max : 0)
    }

    private var paso: CGFloat { lado / 8 }

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
        let jugada = marcada.flatMap { $0 < repaso.jugadas.count ? repaso.jugadas[$0] : nil }
        ZStack(alignment: .topLeading) {
            casillas(jugada)
            piezas
                .id(corte)
                .transition(.opacity)
                .zIndex(1)
            if let jugada {
                Group {
                    flechas(jugada)
                    if revelado >= 1 { insignia(jugada) }
                    globos(jugada)
                }
                .zIndex(2)
            }
        }
        .frame(width: lado, height: lado)
        // Un clic fuera de los letreros cierra el porqué que esté abierto.
        .contentShape(Rectangle())
        .onTapGesture { if explicada != nil { alExplicar(nil) } }
        .clipShape(forma)
        .overlay(forma.strokeBorder(Diseno.tinta.opacity(0.14), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tablero del repaso")
        .accessibilityValue(jugada.map { $0.notas.map(\.texto).joined(separator: ". ") } ?? "")
        .task(id: indice) { await llegar() }
        .onChange(of: Estado(puesta: puesta, marcada: marcada, revelado: revelado), initial: true) { _, estado in
            // Solo en el ensayo con clics: deja anotado por dónde va pasando el tablero.
            guard EnsayoGestos.observado != nil else { return }
            EnsayoGestos.tablero = estado
            EnsayoGestos.historia.append(estado)
        }
    }

    // MARK: El recorrido

    /// Lleva el tablero a la jugada que se mira. Si se pide otra antes de terminar, esta se deja y empieza la nueva
    /// desde donde quedaron las piezas.
    private func llegar() async {
        guard !fija, indice < repaso.jugadas.count, indice + 1 < repaso.fichas.count else { return }
        let camino = Repaso.camino(desde: puesta, a: indice)
        let pasos = repaso.jugadas[indice].notas.count + 1
        let lejos = camino.count > 1
        do {
            if !camino.isEmpty || marcada != indice {
                withAnimation(.easeOut(duration: 0.1)) {
                    marcada = nil
                    revelado = 0
                }
                if lejos {
                    withAnimation(Self.fundir) {
                        corte += 1
                        puesta = camino[0]
                    }
                    try await Task.sleep(for: .milliseconds(Self.esperaMirar))
                }
                // Las casillas de la jugada se pintan en cuanto la pieza sale; la insignia espera a que llegue.
                withAnimation(lejos ? Self.jugarConCalma : Self.jugar) {
                    if let destino = camino.last { puesta = destino }
                    marcada = indice
                }
                if !camino.isEmpty { try await Task.sleep(for: .milliseconds(lejos ? Self.esperaJugarConCalma : Self.esperaJugar)) }
            }
            while revelado < pasos {
                withAnimation(Self.salir) { revelado += 1 }
                if revelado < pasos { try await Task.sleep(for: .milliseconds(revelado == 1 ? Self.esperaInsignia : Self.esperaGlobo)) }
            }
        } catch {
            // Se pidió otra jugada: la tarea que sigue toma el tablero como quedó.
        }
    }

    // MARK: Casillas y piezas

    /// Las casillas, con las dos de la jugada pintadas: en amarillo si estuvo bien y en rojo si fue un error.
    /// Bajo el rey que quedó en jaque va un disco rojo, igual que al jugar.
    private func casillas(_ jugada: Repasada?) -> some View {
        let jaque = revelado >= 1 ? jugada?.jaque : nil
        return Canvas { ctx, _ in
            for i in 0..<64 {
                let c = Casilla(i)
                ctx.fill(Path(Tablero.rect(c, lado: lado, abajo: abajo)), with: .color(c.esClara ? Diseno.casillaClara : Diseno.casillaOscura))
            }
            guard let jugada else { return }
            let mala = jugada.calidad >= .error
            for c in [jugada.jugada.desde, jugada.jugada.hasta] {
                let color = mala ? (c.esClara ? Diseno.errorClara : Diseno.errorOscura)
                                 : (c.esClara ? Diseno.jugadaClara : Diseno.jugadaOscura)
                ctx.fill(Path(Tablero.rect(c, lado: lado, abajo: abajo)), with: .color(color))
            }
            if let jaque {
                let r = Tablero.rect(jaque, lado: lado, abajo: abajo)
                // Del mismo tamaño que en el tablero de juego: entero y de la paridad de la casilla, para que quede centrado.
                var d = (paso * 0.9).rounded()
                if Int(d) % 2 != Int(paso.rounded()) % 2 { d += 1 }
                ctx.fill(Path(ellipseIn: CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d)), with: .color(Diseno.rojo))
            }
        }
        .frame(width: lado, height: lado)
    }

    /// Las piezas de la posición a la vista. Cada una es la misma de principio a fin de la partida: cuando cambia
    /// de casilla, se desliza; cuando la capturan, se desvanece al llegar la otra.
    private var piezas: some View {
        let tamano = paso * 0.92
        let fichas = puesta < repaso.fichas.count ? repaso.fichas[puesta] : []
        // La pieza que se acaba de mover, o la que vuelve si se retrocede, pasa por encima de las demás.
        var enVuelo: Set<Casilla> = []
        if puesta >= 1, puesta - 1 < repaso.jugadas.count { enVuelo.insert(repaso.jugadas[puesta - 1].jugada.hasta) }
        if puesta < repaso.jugadas.count { enVuelo.insert(repaso.jugadas[puesta].jugada.desde) }
        return ZStack(alignment: .topLeading) {
            ForEach(fichas) { ficha in
                VistaPieza(pieza: ficha.pieza)
                    .frame(width: tamano, height: tamano)
                    .position(Tablero.centro(ficha.casilla, lado: lado, abajo: abajo))
                    .zIndex(enVuelo.contains(ficha.casilla) ? 2 : 1)
                    .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.14)),
                                            removal: .opacity.animation(.easeIn(duration: 0.1).delay(0.18))))
            }
        }
        .frame(width: lado, height: lado)
    }

    // MARK: Insignia, flechas y globos

    /// La insignia de la jugada, en la esquina de la casilla donde quedó la pieza.
    private func marcoInsignia(_ jugada: Repasada) -> CGRect {
        let r = Tablero.rect(jugada.jugada.hasta, lado: lado, abajo: abajo)
        let d = (paso * 0.36).rounded(), margen = (paso * 0.04).rounded()
        return CGRect(x: r.maxX - d - margen, y: r.minY + margen, width: d, height: d)
    }

    private func insignia(_ jugada: Repasada) -> some View {
        let marco = marcoInsignia(jugada)
        return Insignia(calidad: jugada.calidad, lado: marco.width)
            .background(Circle().fill(Color.white).padding(-2))
            .position(x: marco.midX, y: marco.midY)
            // Crece en su lugar: puesta con `position` ocupa el tablero entero, y el ancla se da en esa medida.
            .transition(.scale(scale: 0.4, anchor: UnitPoint(x: marco.midX / lado, y: marco.midY / lado)).combined(with: .opacity))
    }

    /// Las flechas de los globos que ya salieron: dorada con filo de tinta la jugada que convenía, y roja con filo
    /// blanco lo que ahora puede hacer el otro. Ninguna se confunde con las piezas blancas ni con las negras.
    private func flechas(_ jugada: Repasada) -> some View {
        ForEach(Array(jugada.notas.enumerated()), id: \.offset) { k, nota in
            if let f = nota.flecha, revelado >= k + 2 {
                Flecha(desde: Tablero.centro(f.desde, lado: lado, abajo: abajo), hasta: Tablero.centro(f.hasta, lado: lado, abajo: abajo),
                       paso: paso, relleno: nota.tono == .idea ? Diseno.oro : Diseno.rojo,
                       filo: nota.tono == .idea ? Diseno.tinta : .white)
                    .frame(width: lado, height: lado)
                    .transition(.opacity)
            }
        }
    }

    /// Los globos de la jugada. El lugar de cada uno se decide con todos a la vez, aunque salgan de a uno:
    /// así ninguno se mueve cuando aparece el siguiente.
    @ViewBuilder
    private func globos(_ jugada: Repasada) -> some View {
        let despues = jugada.indice + 1 < repaso.fichas.count ? repaso.fichas[jugada.indice + 1] : []
        let puestos = Globos.colocar(jugada.notas.map { ($0.casilla, GloboNota.ancho($0.texto, pregunta: !$0.porque.isEmpty)) }, lado: lado, abajo: abajo,
                                     ocupadas: Set(despues.map(\.casilla)), despejar: [marcoInsignia(jugada).insetBy(dx: -2, dy: -2)],
                                     flechas: jugada.notas.compactMap(\.flecha))
        ForEach(Array(zip(jugada.notas, puestos).enumerated()), id: \.offset) { k, par in
            if revelado >= k + 2 {
                GloboNota(nota: par.0, puesto: par.1, abierto: explicada == k, alTocar: fija ? nil : { alExplicar(k) })
                    .transition(.scale(scale: 0.5, anchor: GloboNota.ancla(par.1, lado: lado)).combined(with: .opacity))
            }
        }
        // El porqué del letrero que se tocó: un recuadro pegado a él, del lado que menos tape.
        if let k = explicada, k < puestos.count, revelado >= k + 2, !jugada.notas[k].porque.isEmpty {
            let nota = jugada.notas[k]
            RecuadroPorque(texto: nota.porque, tono: nota.tono,
                           marco: Globos.recuadro(de: puestos[k], tamano: RecuadroPorque.tamano(nota.porque), lado: lado,
                                                  evitar: aLaVista(jugada, menos: k, puestos: puestos),
                                                  piezas: despues.map { Tablero.rect($0.casilla, lado: lado, abajo: abajo) }))
                .transition(.opacity)
        }
    }

    /// Lo que el recuadro de un porqué conviene que no tape: la pieza de la que habla, la jugada que se hizo con su
    /// insignia, las casillas de las flechas y los otros letreros.
    private func aLaVista(_ jugada: Repasada, menos k: Int, puestos: [Globos.Puesto]) -> [CGRect] {
        var casillas = [jugada.notas[k].casilla, jugada.jugada.desde, jugada.jugada.hasta]
        for flecha in jugada.notas.compactMap(\.flecha) { casillas += [flecha.desde, flecha.hasta] }
        return Set(casillas).map { Tablero.rect($0, lado: lado, abajo: abajo) }
            + puestos.enumerated().filter { $0.offset != k }.map(\.element.caja)
    }
}

/// Una flecha de una casilla a otra. Sale del borde de la pieza, no de su centro, y la punta llega al centro
/// de la casilla de destino.
private struct Flecha: View {
    let desde: CGPoint
    let hasta: CGPoint
    let paso: CGFloat
    let relleno: Color
    let filo: Color

    var body: some View {
        Canvas { ctx, _ in
            let a = desde, b = hasta
            let largo = hypot(b.x - a.x, b.y - a.y)
            guard largo > 0 else { return }
            let u = CGPoint(x: (b.x - a.x) / largo, y: (b.y - a.y) / largo), n = CGPoint(x: -u.y, y: u.x)
            let medio = (paso * 0.07).rounded(), ala = (paso * 0.2).rounded(), punta = (paso * 0.36).rounded()
            let inicio = paso * 0.3, cuello = largo - punta
            func p(_ avance: CGFloat, _ lado: CGFloat) -> CGPoint {
                CGPoint(x: a.x + u.x * avance + n.x * lado, y: a.y + u.y * avance + n.y * lado)
            }
            var f = Path()
            f.move(to: p(inicio, -medio))
            f.addLine(to: p(cuello, -medio))
            f.addLine(to: p(cuello, -ala))
            f.addLine(to: p(largo, 0))
            f.addLine(to: p(cuello, ala))
            f.addLine(to: p(cuello, medio))
            f.addLine(to: p(inicio, medio))
            f.closeSubpath()
            ctx.stroke(f, with: .color(filo), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
            ctx.fill(f, with: .color(relleno))
        }
        .allowsHitTesting(false)
    }
}

/// Un globo sobre el tablero: una nota corta con una cola que toca la pieza de la que habla.
/// Blanco con filo de tinta si cuenta algo que pasó, con filo rojo si es lo que salió mal, y dorado si es lo que convenía.
private struct GloboNota: View {
    let nota: Nota
    let puesto: Globos.Puesto
    /// Su porqué está a la vista.
    var abierto = false
    /// Lo que pasa al tocarlo. En las muestras dibujadas no se toca.
    var alTocar: (() -> Void)? = nil

    @State private var encima = false

    private static let letra = NSFont.systemFont(ofSize: 12, weight: .semibold)
    private static let relleno: CGFloat = 9

    /// El signo de pregunta que dice que el letrero se toca: su lado y el aire que lo separa del texto.
    private static let pregunta: CGFloat = 13, antesDePregunta: CGFloat = 4

    /// El ancho de la caja para un texto: el de sus letras más el aire de los lados, en puntos enteros.
    /// Con `pregunta`, además el signo que invita a tocarlo.
    static func ancho(_ texto: String, pregunta conPregunta: Bool = false) -> CGFloat {
        let letras = (texto as NSString).size(withAttributes: [.font: letra]).width
        return max(40, letras.rounded(.up) + 2 * relleno + (conPregunta ? pregunta + antesDePregunta : 0))
    }

    /// Desde dónde crece al salir: la punta de su cola. El globo se pone con `position` y ocupa el tablero entero,
    /// así que el ancla se da en la medida del tablero.
    static func ancla(_ puesto: Globos.Puesto, lado: CGFloat) -> UnitPoint {
        UnitPoint(x: puesto.punta.x / max(1, lado), y: puesto.punta.y / max(1, lado))
    }

    var body: some View {
        let marco = puesto.marco
        let caja = puesto.caja.offsetBy(dx: -marco.minX, dy: -marco.minY)
        let forma = FormaNota(caja: caja, punta: CGPoint(x: puesto.punta.x - marco.minX, y: puesto.punta.y - marco.minY))
        // Con el puntero encima, o con su porqué abierto, se aclara un poco: se nota que responde.
        let vivo = (encima || abierto) && alTocar != nil
        Button { alTocar?() } label: {
            ZStack(alignment: .topLeading) {
                forma.fill(nota.tono == .idea ? Diseno.oro : (vivo ? Diseno.hover : Color.white))
                if nota.tono == .idea, vivo { forma.fill(Color.white.opacity(0.3)) }
                forma.stroke(nota.tono == .peligro ? Diseno.rojo : Diseno.tinta,
                             style: StrokeStyle(lineWidth: Diseno.filoElegido, lineJoin: .round))
                // Si tiene un porqué, un signo de pregunta al final dice que se puede tocar.
                HStack(spacing: Self.antesDePregunta) {
                    Text(nota.texto)
                        .font(Diseno.letra(12, .semibold))
                        .foregroundStyle(Diseno.tinta)
                        .lineLimit(1)
                    if !nota.porque.isEmpty {
                        Image(systemName: "questionmark.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Diseno.tinta.opacity(nota.tono == .idea ? 0.62 : 0.55))
                            .frame(width: Self.pregunta, height: Self.pregunta)
                    }
                }
                .frame(width: caja.width, height: caja.height)
                .offset(x: caja.minX, y: caja.minY)
            }
            .frame(width: marco.width, height: marco.height, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { encima = $0 }
        .manoAlPasar()
        .help("Toca para saber por qué")
        .marcado("Letrero: \(nota.texto)")
        .position(x: marco.midX, y: marco.midY)
        .allowsHitTesting(alTocar != nil && !nota.porque.isEmpty)
    }
}

/// El porqué de un letrero: un recuadro blanco, del color de su filo, con una o dos frases.
private struct RecuadroPorque: View {
    let texto: String
    let tono: Nota.Tono
    let marco: CGRect

    private static let letra = NSFont.systemFont(ofSize: 12.5)
    private static let ancho: CGFloat = 236, relleno: CGFloat = 11, rellenoVertical: CGFloat = 9, entreLineas: CGFloat = 2

    /// Lo que ocupa el recuadro con ese texto: tan ancho como una frase corta, o del ancho fijo con las líneas que haga falta.
    static func tamano(_ texto: String) -> CGSize {
        let parrafo = NSMutableParagraphStyle()
        parrafo.lineSpacing = entreLineas
        let letras = (texto as NSString).boundingRect(with: CGSize(width: ancho - 2 * relleno, height: .greatestFiniteMagnitude),
                                                      options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                      attributes: [.font: letra, .paragraphStyle: parrafo])
        return CGSize(width: min(ancho, letras.width.rounded(.up) + 2 * relleno + 2),
                      height: letras.height.rounded(.up) + 2 * rellenoVertical + 2)
    }

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 8, style: .continuous)
        Text(texto)
            .font(Diseno.letra(12.5))
            .foregroundStyle(Diseno.tinta)
            .lineSpacing(Self.entreLineas)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: marco.width - 2 * Self.relleno, alignment: .leading)
            .frame(width: marco.width, height: marco.height)
            .background(forma.fill(Color.white))
            .overlay(forma.strokeBorder(tono == .peligro ? Diseno.rojo : Diseno.tinta, lineWidth: Diseno.filoElegido))
            .shadow(color: Diseno.tinta.opacity(0.28), radius: 10, y: 4)
            .accessibilityLabel(texto)
            .marcado("Porqué")
            .position(x: marco.midX, y: marco.midY)
            .allowsHitTesting(false)
    }
}

extension View {
    /// La mano que señala, al pasar por algo que se puede tocar y no tiene forma de botón.
    @ViewBuilder
    func manoAlPasar() -> some View {
        if #available(macOS 15.0, *) { pointerStyle(.link) } else { self }
    }
}

/// La forma de un globo del tablero: una caja de esquinas redondeadas con una cola recta hacia su pieza, por el lado
/// que haga falta. Va metida un píxel hacia adentro: el filo de dos píxeles queda entero dentro de su marco.
private struct FormaNota: Shape {
    let caja: CGRect
    let punta: CGPoint

    func path(in _: CGRect) -> Path {
        let c = caja.insetBy(dx: 1, dy: 1)
        let radio: CGFloat = 7
        let lado = Globos.Puesto(caja: caja, punta: punta).lado
        // La cola es más angosta al costado: ahí el tramo recto de la caja es corto.
        let medio: CGFloat = lado == .encima || lado == .debajo ? 5 : 4
        var p = Path()
        p.move(to: CGPoint(x: c.minX + radio, y: c.minY))
        if lado == .debajo {
            p.addLine(to: CGPoint(x: punta.x - medio, y: c.minY))
            p.addLine(to: CGPoint(x: punta.x, y: punta.y + 1))
            p.addLine(to: CGPoint(x: punta.x + medio, y: c.minY))
        }
        p.addArc(tangent1End: CGPoint(x: c.maxX, y: c.minY), tangent2End: CGPoint(x: c.maxX, y: c.maxY), radius: radio)
        if lado == .izquierda {
            p.addLine(to: CGPoint(x: c.maxX, y: punta.y - medio))
            p.addLine(to: CGPoint(x: punta.x - 1, y: punta.y))
            p.addLine(to: CGPoint(x: c.maxX, y: punta.y + medio))
        }
        p.addArc(tangent1End: CGPoint(x: c.maxX, y: c.maxY), tangent2End: CGPoint(x: c.minX, y: c.maxY), radius: radio)
        if lado == .encima {
            p.addLine(to: CGPoint(x: punta.x + medio, y: c.maxY))
            p.addLine(to: CGPoint(x: punta.x, y: punta.y - 1))
            p.addLine(to: CGPoint(x: punta.x - medio, y: c.maxY))
        }
        p.addArc(tangent1End: CGPoint(x: c.minX, y: c.maxY), tangent2End: CGPoint(x: c.minX, y: c.minY), radius: radio)
        if lado == .derecha {
            p.addLine(to: CGPoint(x: c.minX, y: punta.y + medio))
            p.addLine(to: CGPoint(x: punta.x + 1, y: punta.y))
            p.addLine(to: CGPoint(x: c.minX, y: punta.y - medio))
        }
        p.addArc(tangent1End: CGPoint(x: c.minX, y: c.minY), tangent2End: CGPoint(x: c.maxX, y: c.minY), radius: radio)
        p.closeSubpath()
        return p
    }
}

/// Quién iba ganando a lo largo de la partida: una columna por jugada, hacia arriba y en tinta cuando la ventaja era
/// de la persona, hacia abajo y en gris cuando era del rival. Las columnas caen en píxeles enteros.
/// Un clic en una columna, o arrastrar sobre ellas, lleva a esa jugada.
struct GraficaVentaja: View {
    let repaso: Repaso
    /// La jugada que se está mirando.
    let indice: Int
    var alElegir: ((Int) -> Void)?

    static let colorPersona = Diseno.tinta
    static let colorRival = Diseno.gris2

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, tamano in dibujar(&ctx, tamano) }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { gesto in
                    guard let i = Columnas.indice(en: gesto.location.x, de: repaso.jugadas.count, ancho: geo.size.width) else { return }
                    alElegir?(i)
                })
        }
        .accessibilityLabel("Quién iba ganando")
    }

    private func dibujar(_ ctx: inout GraphicsContext, _ tamano: CGSize) {
        let ancho = tamano.width, medio = (tamano.height / 2).rounded()
        // Queda un margen arriba y abajo para los puntos que marcan los momentos.
        let tope = medio - 7
        let n = repaso.jugadas.count
        guard n > 0, indice < n else { return }
        func borde(_ i: Int) -> CGFloat { Columnas.borde(i, de: n, ancho: ancho) }
        func alto(_ i: Int) -> CGFloat { ((CGFloat(repaso.ventaja[i + 1]) - 0.5) * 2 * tope).rounded() }

        // La jugada que se mira: su columna entera, de fondo.
        ctx.fill(Path(CGRect(x: borde(indice), y: 0, width: max(1, borde(indice + 1) - borde(indice)), height: tamano.height)),
                 with: .color(Diseno.linea))
        for i in 0..<n {
            let h = alto(i), x = borde(i), w = borde(i + 1) - x
            if h > 0 {
                ctx.fill(Path(CGRect(x: x, y: medio - h, width: w, height: h)), with: .color(Self.colorPersona))
            } else if h < 0 {
                ctx.fill(Path(CGRect(x: x, y: medio + 1, width: w, height: -h)), with: .color(Self.colorRival))
            }
        }
        ctx.fill(Path(CGRect(x: 0, y: medio, width: ancho, height: 1)), with: .color(Diseno.gris2))

        func marca(_ i: Int, _ color: Color, _ d: CGFloat) {
            let h = alto(i)
            let cx = ((borde(i) + borde(i + 1)) / 2).rounded(), cy = h >= 0 ? medio - h : medio + 1 - h
            let caja = CGRect(x: cx - d / 2, y: cy - d / 2, width: d, height: d)
            ctx.fill(Path(ellipseIn: caja.insetBy(dx: -2, dy: -2)), with: .color(.white))
            ctx.fill(Path(ellipseIn: caja), with: .color(color))
        }
        func color(_ c: Calidad) -> Color { c >= .error ? Diseno.rojo : (c == .genial ? Diseno.oro : Diseno.tinta) }
        // Los momentos de la partida y, más grande, la jugada que se mira.
        for i in repaso.momentos where i != indice { marca(i, color(repaso.jugadas[i].calidad), 8) }
        marca(indice, color(repaso.jugadas[indice].calidad), 10)
    }
}

/// Botón chico de una esquina, sin contorno: solo su ícono, con un fondo suave al pasar el mouse.
private struct EstiloBotonChico: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Cuerpo(configuration: configuration) }

    private struct Cuerpo: View {
        let configuration: Configuration
        @State private var encima = false

        var body: some View {
            let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
            configuration.label
                .foregroundStyle(encima ? Diseno.tinta : Diseno.gris)
                .frame(width: 24, height: 24)
                .background(forma.fill(encima ? Diseno.hover : Color.white))
                .opacity(configuration.isPressed ? 0.75 : 1)
                .contentShape(forma)
                .onHover { encima = $0 }
        }
    }
}

/// El panel de la derecha durante el repaso.
struct PanelRepaso: View {
    let modelo: ModeloApp
    let repaso: Repaso
    let indice: Int
    /// Con la ventana en su tamaño mínimo el panel es más bajo: las filas y la gráfica se aprietan un poco.
    var apretado = false
    var fija = false

    var body: some View {
        let rival = modelo.contrincante
        let jugada = repaso.jugadas[indice]
        let esPersona = jugada.bando == repaso.humano
        let aire: CGFloat = apretado ? 9 : 12
        let retrato: CGFloat = apretado ? 48 : 56
        VStack(alignment: .leading, spacing: 0) {
            // Todo lo de arriba ocupa lo que pide, ni más ni menos: así ningún texto se achica para hacerle lugar a la frase.
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    Text("Repaso")
                        .font(Diseno.letra(17, .semibold))
                        .foregroundStyle(Diseno.tinta)
                    Spacer(minLength: 0)
                    Button {
                        withAnimation(Diseno.cambio) { modelo.cerrarRepaso() }
                    } label: {
                        Icono(glifo: .cerrar, tamano: 13)
                    }
                    .buttonStyle(EstiloBotonChico())
                    .help("Cierra el repaso y vuelve al resumen (Esc)")
                    .accessibilityLabel("Cerrar el repaso")
                    .marcado("Repaso: cerrar")
                }
                Text(resumen)
                    .font(Diseno.letra(12.5))
                    .foregroundStyle(Diseno.gris)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Filete().padding(.vertical, aire)

                cuenta(rival: rival)
                Filete().padding(.vertical, aire)

                // De quién es cada color, escrito. Si los nombres son largos, la leyenda baja a su propia línea.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        Rotulo(texto: "Quién iba ganando")
                        Spacer(minLength: 6)
                        leyenda(rival: rival)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Rotulo(texto: "Quién iba ganando")
                        leyenda(rival: rival)
                    }
                }
                GraficaVentaja(repaso: repaso, indice: indice) { modelo.repasar($0) }
                    .frame(height: apretado ? 58 : 70)
                    .padding(.top, 8)
                    .help("Haz clic en una columna para ir a esa jugada")
                    .marcado("Repaso: gráfica")
                Filete().padding(.vertical, aire)

                // Si la jugada es uno de los momentos clave, se dice cuál y de qué tipo: la mejor jugada propia o un error.
                if let momento = repaso.momento(en: indice) {
                    (Text("Momento clave \(momento.numero) de \(momento.de)").font(Diseno.letra(11.5, .semibold)).foregroundStyle(Diseno.tinta)
                        + Text(momento.acierto ? " · tu mejor jugada" : " · un error").font(Diseno.letra(11.5)).foregroundStyle(Diseno.gris))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.bottom, 6)
                        .marcado("Repaso: cuál momento")
                }
                // La jugada que se mira: quién la hizo, con la cara que le corresponde, qué tal fue y por qué.
                HStack(spacing: 10) {
                    Retrato(personaje: esPersona ? modelo.jugador : rival.personaje, gesto: jugada.calidad.gesto,
                            fondo: esPersona ? modelo.fondoJugador : rival.fondo, vivo: !fija)
                        .frame(width: retrato, height: retrato)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Jugada \(indice / 2 + 1) de \((repaso.jugadas.count + 1) / 2) · \(esPersona ? modelo.nombreJugador : rival.nombre)")
                            .font(Diseno.letra(11.5))
                            .foregroundStyle(Diseno.gris)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        HStack(spacing: 6) {
                            Insignia(calidad: jugada.calidad, lado: 22)
                            Text(jugada.calidad.nombre)
                                .font(Diseno.letra(17, .semibold))
                                .foregroundStyle(Diseno.tinta)
                        }
                        Text("\(indice / 2 + 1)\(jugada.bando == .blancas ? "." : "…") \(jugada.anotada)")
                            .font(Diseno.letra(12.5).monospacedDigit())
                            .foregroundStyle(Diseno.gris)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
            .fixedSize(horizontal: false, vertical: true)

            // La frase y, en gris, la invitación a tocar los letreros del tablero: cada uno explica su porqué.
            // Si con la invitación no cabe, que solo pasa con la ventana mínima y una frase larga, va la frase sola.
            ViewThatFits(in: .vertical) {
                frase(jugada, invitando: true)
                frase(jugada, invitando: false)
            }
            .padding(.top, 8)
            .padding(.bottom, 6)
            // Este bloque se queda con el alto que sobra: así sabe cuánto lugar tiene de verdad.
            .frame(maxHeight: .infinity, alignment: .topLeading)
            recorrer
            salir
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func frase(_ jugada: Repasada, invitando: Bool) -> some View {
        (Text(jugada.frase).foregroundStyle(Diseno.tinta) + Text(invitando ? invitacion(jugada) : "").foregroundStyle(Diseno.gris))
            .font(Diseno.letra(13))
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// La invitación a tocar los letreros de la jugada, si los tiene. Nombra el letrero cuando es uno solo.
    private func invitacion(_ jugada: Repasada) -> String {
        let letreros = jugada.notas.filter { !$0.porque.isEmpty }
        guard let primero = letreros.first else { return "" }
        return letreros.count == 1 ? " Toca \"\(primero.texto)\" en el tablero para saber por qué."
                                   : " Toca un letrero del tablero para saber por qué."
    }

    // MARK: La cuenta

    /// El ancho de las dos columnas de números: el que pide el nombre más largo, sin quitarle su lugar a "Más o menos".
    private func anchoColumna(rival: Contrincante) -> CGFloat {
        let letras = max(modelo.nombreJugador.count, rival.nombreCorto.count)
        return max(44, min(68, (CGFloat(letras) * 6.5).rounded() + 10))
    }

    /// Cuántas jugadas hubo de cada tipo, las de la persona y las del rival.
    private func cuenta(rival: Contrincante) -> some View {
        let columna = anchoColumna(rival: rival)
        return VStack(alignment: .leading, spacing: 0) {
            // Cada nombre deja un respiro a su izquierda: dos nombres largos no se tocan.
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Text(modelo.nombreJugador).padding(.leading, 6).frame(width: columna, alignment: .trailing)
                Text(rival.nombreCorto).padding(.leading, 6).frame(width: columna, alignment: .trailing)
            }
            .font(Diseno.letra(11.5))
            .foregroundStyle(Diseno.gris)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            ForEach(Calidad.allCases, id: \.self) { c in
                HStack(spacing: 0) {
                    Insignia(calidad: c, lado: 20)
                    Text(c.nombre).font(Diseno.letra(13)).lineLimit(1).padding(.leading, 8)
                    Spacer(minLength: 0)
                    Text("\(repaso.cuenta(c, de: repaso.humano))")
                        .font(Diseno.letra(13, .semibold).monospacedDigit())
                        .frame(width: columna, alignment: .trailing)
                    Text("\(repaso.cuenta(c, de: repaso.humano.rival))")
                        .font(Diseno.letra(13).monospacedDigit())
                        .foregroundStyle(Diseno.gris)
                        .frame(width: columna, alignment: .trailing)
                }
                .foregroundStyle(Diseno.tinta)
                .frame(height: apretado ? 22 : 24)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func leyenda(rival: Contrincante) -> some View {
        HStack(spacing: 10) {
            ForEach([(modelo.nombreJugador, GraficaVentaja.colorPersona), (rival.nombreCorto, GraficaVentaja.colorRival)], id: \.0) { nombre, color in
                HStack(spacing: 4) {
                    Rectangle().fill(color).frame(width: 8, height: 8)
                    Text(nombre).font(Diseno.letra(11.5)).foregroundStyle(Diseno.gris).lineLimit(1)
                }
            }
        }
    }

    // MARK: Botones

    /// Recorrer la partida: de a una jugada o saltando al momento clave que sigue. El botón dice a cuál va.
    private var recorrer: some View {
        let destino = repaso.momentoSiguiente(a: indice).flatMap { repaso.momento(en: $0) }
        let rotulo = destino.map { "Momento clave \($0.numero) de \($0.de)" }
            ?? (repaso.momento(en: indice).map { "Momento clave \($0.numero) de \($0.de)" } ?? "Sin momentos clave")
        return HStack(spacing: 6) {
            Button { modelo.repasar(indice - 1) } label: { Icono(glifo: .anterior, tamano: 14) }
                .buttonStyle(EstiloBoton())
                .frame(width: 40)
                .disabled(indice == 0)
                .help("Jugada anterior (flecha izquierda)")
                .accessibilityLabel("Jugada anterior")
                .marcado("Repaso: anterior")
            Button { modelo.repasar(indice + 1) } label: { Icono(glifo: .siguiente, tamano: 14) }
                .buttonStyle(EstiloBoton())
                .frame(width: 40)
                .disabled(indice == repaso.jugadas.count - 1)
                .help("Jugada siguiente (flecha derecha)")
                .accessibilityLabel("Jugada siguiente")
                .marcado("Repaso: siguiente")
            Button { modelo.repasarMomento() } label: { Text(rotulo).lineLimit(1).minimumScaleFactor(0.85).padding(.horizontal, 6) }
                .buttonStyle(EstiloBoton())
                .disabled(destino == nil)
                .help("Los momentos clave son tu mejor jugada y tus errores más caros. Este botón te lleva al que sigue.")
                .accessibilityLabel(destino == nil ? rotulo : "Ir al \(rotulo.lowercased())")
                .marcado("Repaso: momento")
        }
    }

    /// Lo que sigue después de repasar: lo mismo que ofrece el resumen.
    private var salir: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(Diseno.cambio) { modelo.irAlCastillo() }
            } label: {
                HStack(spacing: 6) { Icono(glifo: .castillo, tamano: 13); Text("Castillo") }
            }
            .buttonStyle(EstiloBoton())
            .frame(width: 92)
            .marcado("Repaso: Castillo")

            if gano, let siguiente = modelo.siguienteRival {
                Button {
                    withAnimation(Diseno.cambio) { modelo.jugar(contra: siguiente.nivel) }
                } label: {
                    HStack(spacing: 6) {
                        Text("Contra \(siguiente.nombreCorto)").lineLimit(1).minimumScaleFactor(0.85)
                        Icono(glifo: .flecha, tamano: 13)
                    }
                    .padding(.horizontal, 6)
                }
                .buttonStyle(EstiloBoton(principal: true))
                .marcado("Repaso: contra")
            } else {
                Button {
                    withAnimation(Diseno.cambio) { modelo.revancha() }
                } label: {
                    HStack(spacing: 6) { Icono(glifo: .jugar, tamano: 12); Text("Revancha") }
                }
                .buttonStyle(EstiloBoton(principal: true))
                .marcado("Repaso: Revancha")
            }
        }
    }

    private var gano: Bool {
        modelo.mesa.partida.final?.ganador == repaso.humano
    }

    private var resumen: String {
        let rival = modelo.contrincante.nombre
        let jugadas = (repaso.jugadas.count + 1) / 2
        let cuantas = jugadas == 1 ? "1 jugada" : "\(jugadas) jugadas"
        switch modelo.mesa.partida.final?.ganador {
        case .some(let ganador): return ganador == repaso.humano ? "Le ganaste a \(rival) en \(cuantas)" : "Ganó \(rival) en \(cuantas)"
        default: return "Tablas con \(rival) en \(cuantas)"
        }
    }
}
