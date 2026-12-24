import SwiftUI

// Las medallas y el reto del día: el álbum, la medalla dibujada, el botón que lleva al álbum, la línea del reto del día
// en el castillo y las piezas capturadas junto a cada personaje.

/// Una medalla: una cinta roja y un disco dorado con su emblema. La que falta va en blanco y gris, con el emblema
/// apenas marcado: se ve qué hay por ganar.
struct VistaMedalla: View {
    let medalla: Medalla?
    var ganada = true
    var lado: CGFloat = 56

    var body: some View {
        let filo: CGFloat = lado >= 40 ? 2 : 1
        let d = (lado * 0.74).rounded()
        let arriba = lado - d - filo / 2
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                // La cinta: dos tiras que bajan hacia el disco.
                for lado_ in [-1.0, 1.0] as [CGFloat] {
                    var tira = Path()
                    let x0 = lado / 2 + lado_ * lado * 0.08, x1 = lado / 2 + lado_ * lado * 0.3
                    tira.move(to: CGPoint(x: x1, y: filo / 2))
                    tira.addLine(to: CGPoint(x: x1 - lado_ * lado * 0.15, y: filo / 2))
                    tira.addLine(to: CGPoint(x: x0 - lado_ * lado * 0.08, y: arriba + d * 0.4))
                    tira.addLine(to: CGPoint(x: x0 + lado_ * lado * 0.08, y: arriba + d * 0.4))
                    tira.closeSubpath()
                    ctx.fill(tira, with: .color(ganada ? Diseno.rojo : Diseno.linea))
                    ctx.stroke(tira, with: .color(ganada ? Diseno.tinta : Diseno.gris2), style: StrokeStyle(lineWidth: filo, lineJoin: .round))
                }
                let disco = Path(ellipseIn: CGRect(x: (lado - d) / 2, y: arriba, width: d, height: d))
                ctx.fill(disco, with: .color(ganada ? Diseno.oro : Color.white))
                ctx.stroke(disco, with: .color(ganada ? Diseno.tinta : Diseno.gris2), lineWidth: filo)
                if lado >= 40 {
                    let r = d * 0.84
                    let aro = Path(ellipseIn: CGRect(x: (lado - r) / 2, y: arriba + (d - r) / 2, width: r, height: r))
                    ctx.stroke(aro, with: .color((ganada ? Diseno.tinta : Diseno.gris2).opacity(0.3)), lineWidth: 1)
                }
            }
            if let medalla, lado >= 30 {
                emblema(medalla.emblema, d: d)
                    .frame(width: d, height: d)
                    .offset(x: (lado - d) / 2, y: arriba)
                    .opacity(ganada ? 1 : 0.28)
            }
        }
        .frame(width: lado, height: lado)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func emblema(_ e: Emblema, d: CGFloat) -> some View {
        switch e {
        case .pieza(let tipo, let bando):
            VistaPieza(pieza: Pieza(bando: bando, tipo: tipo))
                .frame(width: (d * 0.62).rounded(), height: (d * 0.62).rounded())
        case .numero(let n):
            Text(n)
                .font(Diseno.letra((d * 0.4).rounded(), .bold).monospacedDigit())
                .foregroundStyle(Diseno.tinta)
        case .estrella:
            Estrella(tamano: (d * 0.6).rounded(), filo: 2)
        }
    }
}

/// El botón del castillo que lleva al álbum, con cuántas medallas lleva.
struct BotonMedallas: View {
    let modelo: ModeloApp
    @State private var encima = false

    var body: some View {
        let ganadas = modelo.perfil.medallas.count
        let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
        Button {
            withAnimation(Diseno.cambio) { modelo.irAMedallas() }
        } label: {
            HStack(spacing: 5) {
                VistaMedalla(medalla: nil, ganada: ganadas > 0, lado: 18)
                Text("Medallas")
                    .font(Diseno.letra(12.5, .medium))
                    .foregroundStyle(Diseno.tinta)
                Text("\(ganadas) de \(Medallas.todas.count)")
                    .font(Diseno.letra(12.5, .medium).monospacedDigit())
                    .foregroundStyle(Diseno.gris)
            }
            .padding(.horizontal, 7)
            .frame(height: 26)
            .background(forma.fill(encima ? Diseno.hover : Color.white))
            .contentShape(forma)
        }
        .buttonStyle(.plain)
        .onHover { encima = $0 }
        .help("Tus medallas y el reto del día")
        .accessibilityLabel("Medallas: \(ganadas) de \(Medallas.todas.count)")
        .marcado("Castillo: medallas")
    }
}

/// El reto del día en el castillo, en una línea: qué hay que hacer hoy y cómo va la racha.
struct LineaRetoDelDia: View {
    let modelo: ModeloApp

    var body: some View {
        let reto = modelo.retoDelDia
        let cumplido = modelo.perfil.cumplioElDia(modelo.hoy)
        let racha = modelo.racha
        HStack(spacing: 6) {
            Estrella(tamano: 15, hueca: !cumplido, filo: 1)
            (Text("Reto del día: ").font(Diseno.letra(13, .semibold)) + Text(reto.texto).font(Diseno.letra(13)))
                .foregroundStyle(Diseno.tinta)
                .strikethrough(false)
            Spacer(minLength: 8)
            Text(estado(cumplido: cumplido, racha: racha))
                .font(Diseno.letra(12, cumplido ? .medium : .regular))
                .foregroundStyle(Diseno.gris)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .help(reto.pista + " Se cumple en cualquier partida de hoy, contra cualquier rival.")
        .accessibilityElement(children: .combine)
        .marcado("Castillo: reto del día")
    }

    private func estado(cumplido: Bool, racha: Int) -> String {
        let dias = racha == 1 ? "1 día" : "\(racha) días"
        if cumplido { return racha > 1 ? "Cumplido · \(dias) seguidos" : "Cumplido hoy" }
        return racha > 0 ? "Racha de \(dias) · +\(RetoDelDia.puntos)" : "+\(RetoDelDia.puntos) puntos"
    }
}

/// Las piezas que alguien lleva capturadas, juntas por tipo, y cuánto material de ventaja tiene si va arriba.
struct Capturas: View {
    let tipos: [Tipo]
    /// El color de las piezas capturadas: el del otro.
    let bando: Bando
    let ventaja: Int
    var lado: CGFloat = 20

    var body: some View {
        let grupos = Tipo.allCases.compactMap { t -> (Tipo, Int)? in
            let n = tipos.filter { $0 == t }.count
            return n > 0 ? (t, n) : nil
        }
        HStack(spacing: 5) {
            ForEach(grupos, id: \.0) { tipo, n in
                // Las del mismo tipo, encimadas: se cuentan igual y ocupan menos.
                HStack(spacing: -(lado * 0.55).rounded()) {
                    ForEach(0..<n, id: \.self) { _ in
                        VistaPieza(pieza: Pieza(bando: bando, tipo: tipo)).frame(width: lado, height: lado)
                    }
                }
            }
            if ventaja > 0 {
                Text("+\(ventaja)")
                    .font(Diseno.letra(11.5, .semibold).monospacedDigit())
                    .foregroundStyle(Diseno.gris)
            }
        }
        .frame(height: lado)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tipos.isEmpty ? "Sin capturas" : "Capturó: " + tipos.map(\.nombre).joined(separator: ", "))
    }
}

/// El álbum: las quince medallas a la izquierda y, a la derecha, el reto del día con la racha.
struct VistaMedallas: View {
    let modelo: ModeloApp
    let disposicion: Disposicion
    var fija = false

    private static let hueco: CGFloat = 10

    var body: some View {
        let area = disposicion.tablero, panel = disposicion.panel
        ZStack(alignment: .topLeading) {
            album
                .frame(width: area.width, height: area.height, alignment: .topLeading)
                .offset(x: area.minX, y: area.minY)
            lado
                .frame(width: panel.width, height: panel.height, alignment: .topLeading)
                .offset(x: panel.minX, y: panel.minY)
        }
    }

    private var album: some View {
        let tiene = modelo.perfil.medallas
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Medallas")
                    .font(Diseno.letra(26, .bold))
                    .tracking(Diseno.espaciado(-0.03, 26))
                    .foregroundStyle(Diseno.tinta)
                Spacer()
                Text("\(tiene.count) de \(Medallas.todas.count)")
                    .font(Diseno.letra(12.5, .medium).monospacedDigit())
                    .foregroundStyle(Diseno.gris)
            }
            Text("Cada una se gana una sola vez y queda para siempre.")
                .font(Diseno.letra(13))
                .foregroundStyle(Diseno.gris)
                .lineLimit(1)
                .padding(.top, 4)
            GeometryReader { geo in
                let ancho = (geo.size.width - 4 * Self.hueco) / 5
                let alto = (geo.size.height - 2 * Self.hueco) / 3
                VStack(spacing: Self.hueco) {
                    ForEach(0..<3, id: \.self) { fila in
                        HStack(spacing: Self.hueco) {
                            ForEach(Medallas.todas[(fila * 5)..<(fila * 5 + 5)]) { m in
                                TarjetaMedalla(medalla: m, ganada: tiene.contains(m.id), alto: alto)
                                    .frame(width: ancho, height: alto)
                            }
                        }
                    }
                }
            }
            .padding(.top, 14)
        }
    }

    private var lado: some View {
        let reto = modelo.retoDelDia
        let cumplido = modelo.perfil.cumplioElDia(modelo.hoy)
        let racha = modelo.racha
        return VStack(alignment: .leading, spacing: 0) {
            Rotulo(texto: "Reto del día")
            HStack(alignment: .top, spacing: 8) {
                Estrella(tamano: 20, hueca: !cumplido, filo: 1)
                    .padding(.top, 1)
                Text(reto.texto)
                    .font(Diseno.letra(17, .semibold))
                    .foregroundStyle(Diseno.tinta)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 6)
            Text(reto.pista)
                .font(Diseno.letra(13))
                .foregroundStyle(Diseno.tinta)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Text(cumplido ? "Cumplido hoy. Mañana hay otro."
                          : "Se cumple en cualquier partida de hoy, contra cualquier rival. Da \(RetoDelDia.puntos) puntos.")
                .font(Diseno.letra(12.5))
                .foregroundStyle(Diseno.gris)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            Filete().padding(.vertical, 14)

            Rotulo(texto: "Racha")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(racha)")
                    .font(Diseno.letra(34, .bold).monospacedDigit())
                    .foregroundStyle(racha > 0 ? Diseno.tinta : Diseno.gris2)
                Text(racha == 1 ? "día seguido" : "días seguidos")
                    .font(Diseno.letra(13, .medium))
                    .foregroundStyle(Diseno.tinta)
            }
            .padding(.top, 2)
            Text(textoRacha(racha: racha, cumplido: cumplido))
                .font(Diseno.letra(12.5))
                .foregroundStyle(Diseno.gris)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
            Spacer(minLength: 12)
            Button {
                withAnimation(Diseno.cambio) { modelo.irAlCastillo() }
            } label: {
                HStack(spacing: 6) { Icono(glifo: .castillo, tamano: 13); Text("Castillo") }
            }
            .buttonStyle(EstiloBoton())
            .help("Vuelve al castillo")
            .marcado("Medallas: castillo")
        }
        .accessibilityElement(children: .contain)
    }

    private func textoRacha(racha: Int, cumplido: Bool) -> String {
        let mejor = modelo.perfil.mejorRacha
        let record = mejor > racha ? " Tu mejor racha: \(mejor) días." : ""
        if racha == 0 { return "Cumple el reto de hoy para empezar una." + record }
        if cumplido { return "Vuelve mañana para que siga creciendo." + record }
        return "Si cumples el de hoy, sube a \(racha + 1)." + record
    }
}

/// Una medalla del álbum con su nombre y cómo se gana.
private struct TarjetaMedalla: View {
    let medalla: Medalla
    let ganada: Bool
    let alto: CGFloat

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let lado: CGFloat = alto >= 170 ? 64 : 52
        VStack(spacing: 0) {
            VistaMedalla(medalla: medalla, ganada: ganada, lado: lado)
            Text(medalla.nombre)
                .font(Diseno.letra(12.5, .semibold))
                .foregroundStyle(ganada ? Diseno.tinta : Diseno.gris)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Text(medalla.texto)
                .font(Diseno.letra(11))
                .foregroundStyle(ganada ? Diseno.gris : Diseno.gris2)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .padding(.horizontal, 8)
        // Todas arriba, a la misma altura: las medallas de una fila quedan alineadas aunque sus textos midan distinto.
        .padding(.top, alto >= 170 ? 18 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(forma.fill(Color.white))
        .overlay(forma.strokeBorder(ganada ? Diseno.tinta.opacity(0.14) : Diseno.linea, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(medalla.nombre). \(medalla.texto) \(ganada ? "Ganada." : "Todavía no.")")
        .marcado("Medalla \(medalla.id)")
    }
}
