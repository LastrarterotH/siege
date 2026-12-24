import SwiftUI

/// El castillo: la muralla con sus ocho torres, los ocho rivales en orden con sus estrellas, cuáles ya cayeron y cuál
/// sigue. A la derecha, el duelo: quien juega y el rival elegido (`VistaDuelo`).
struct VistaCastillo: View {
    let modelo: ModeloApp
    let disposicion: Disposicion
    var fija = false

    private static let hueco: CGFloat = 10

    var body: some View {
        let area = disposicion.tablero, panel = disposicion.panel
        ZStack(alignment: .topLeading) {
            rivales
                .frame(width: area.width, height: area.height, alignment: .topLeading)
                .offset(x: area.minX, y: area.minY)
            VistaDuelo(modelo: modelo, alto: panel.height, fija: fija)
                .frame(width: panel.width, height: panel.height, alignment: .topLeading)
                .offset(x: panel.minX, y: panel.minY)
        }
    }

    // MARK: Los ocho

    private var rivales: some View {
        let estrellas = modelo.perfil.totalDeEstrellas
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Logotipo(tamano: 28)
                Spacer()
                BotonMedallas(modelo: modelo)
                    .padding(.trailing, 8)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                // Las estrellas de los retos: cuántas lleva de las veinticuatro. El avance del asedio se ve en la muralla.
                HStack(spacing: 5) {
                    Estrella(tamano: 15, filo: 1)
                    Text("\(estrellas) de \(Retos.todos.count)")
                        .font(Diseno.letra(12.5, .medium).monospacedDigit())
                        .foregroundStyle(Diseno.gris)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(estrellas) de \(Retos.todos.count) estrellas")
                .marcado("Castillo: estrellas")
            }
            // Debajo del nombre, el reto del día: lo que invita a volver cada día.
            LineaRetoDelDia(modelo: modelo)
                .padding(.top, 6)
            VistaMuralla(modelo: modelo, vivo: !fija)
                .padding(.top, 10)
            GeometryReader { geo in
                let ancho = (geo.size.width - 3 * Self.hueco) / 4
                let alto = (geo.size.height - Self.hueco) / 2
                VStack(spacing: Self.hueco) {
                    ForEach(0..<2, id: \.self) { fila in
                        HStack(spacing: Self.hueco) {
                            ForEach(Elenco.todos[(fila * 4)..<(fila * 4 + 4)]) { r in
                                TarjetaRival(rival: r, estado: estado(de: r.nivel), estrellas: modelo.perfil.estrellas(deNivel: r.nivel),
                                             elegida: modelo.elegido == r.nivel, vivo: !fija) {
                                    modelo.elegido = r.nivel
                                }
                                .frame(width: ancho, height: alto)
                            }
                        }
                    }
                }
            }
            .padding(.top, 10)
        }
    }

    private func estado(de nivel: Int) -> TarjetaRival.Estado {
        if modelo.perfil.vencidos.contains(nivel) { return .vencido }
        if !modelo.abierto(nivel) { return .cerrado }
        return modelo.partidaAMedias && modelo.nivel == nivel ? .aMedias : .abierto
    }
}

/// Un rival en el castillo: su retrato, su nombre y si ya cayó, si está abierto o si sigue cerrado.
private struct TarjetaRival: View {
    enum Estado { case vencido, aMedias, abierto, cerrado }

    let rival: Contrincante
    let estado: Estado
    /// Cuántas de sus tres estrellas ya se ganaron.
    var estrellas = 0
    let elegida: Bool
    var vivo = true
    let accion: () -> Void
    @State private var encima = false

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Button(action: accion) {
            VStack(spacing: 0) {
                Retrato(personaje: rival.personaje, gesto: rival.gesto, fondo: rival.fondo, apagado: estado == .cerrado, vivo: vivo)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(rival.nombre)
                    .font(Diseno.letra(13.5, .semibold))
                    .foregroundStyle(estado == .cerrado ? Diseno.gris : Diseno.tinta)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 4)
                Text(rival.quien)
                    .font(Diseno.letra(11.5))
                    .foregroundStyle(Diseno.gris)
                    .lineLimit(1)
                // Sus tres estrellas. Un rival cerrado todavía no las muestra, pero guarda el lugar.
                TresEstrellas(ganadas: estrellas)
                    .opacity(estado == .cerrado ? 0 : 1)
                    .padding(.top, 5)
                marca
                    .frame(height: 18)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 8)
            .padding(.top, 6)
            .padding(.bottom, 9)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(forma.fill(encima && !elegida ? Diseno.hover : Color.white))
            .overlay(forma.strokeBorder(elegida ? Diseno.tinta : Diseno.linea, lineWidth: elegida ? Diseno.filoElegido : Diseno.filo))
            .contentShape(forma)
        }
        .buttonStyle(.plain)
        .onHover { encima = $0 }
        .accessibilityLabel("\(rival.nombre), \(rival.quien)")
        .marcado("\(rival.nombre), \(rival.quien)")
        .accessibilityAddTraits(elegida ? .isSelected : [])
    }

    @ViewBuilder private var marca: some View {
        switch estado {
        case .vencido:
            HStack(spacing: 4) { Icono(glifo: .listo, tamano: 12); Text("Vencido") }
                .font(Diseno.letra(11.5, .semibold))
                .foregroundStyle(Diseno.tinta)
        case .aMedias:
            Text("Partida a medias")
                .font(Diseno.letra(11.5, .semibold))
                .foregroundStyle(Diseno.rojo)
        case .abierto:
            Text("Te espera")
                .font(Diseno.letra(11.5, .semibold))
                .foregroundStyle(Diseno.rojo)
        case .cerrado:
            HStack(spacing: 4) { Icono(glifo: .candado, tamano: 11); Text("Cerrado") }
                .font(Diseno.letra(11.5))
                .foregroundStyle(Diseno.gris2)
        }
    }
}
