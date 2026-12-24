import SwiftUI

// El reloj de torneo: el visor de cada bando durante la partida y el menú del castillo donde se elige el ritmo.

/// El visor del reloj de un bando. El que corre va en tinta; el que espera, en gris; con 20 segundos o menos, en rojo.
/// Es una vista aparte a propósito: es la única que se redibuja cada segundo.
struct VistaReloj: View {
    let modelo: ModeloApp
    let bando: Bando
    /// Con cuántos segundos avisa que queda poco.
    static let apuro = 20

    var body: some View {
        let s = modelo.segundos[bando] ?? 0
        let corre = modelo.correReloj(bando)
        let apurado = s <= Self.apuro && (corre || s == 0)
        Text(Reloj.texto(s))
            .font(Diseno.letra(17, .semibold).monospacedDigit())
            .foregroundStyle(corre || apurado ? Color.white : Diseno.gris)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(apurado ? Diseno.rojo : (corre ? Diseno.tinta : Diseno.suave)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Reloj: quedan \(Reloj.texto(s))")
            .marcado(bando == modelo.mesa.humano ? "Reloj propio" : "Reloj del rival")
    }
}

/// El menú del reloj: sin reloj, o uno de los tres ritmos oficiales.
@MainActor final class MenuReloj: NSObject {
    private let modelo: ModeloApp
    private let opciones: [Ritmo?] = [nil] + Ritmo.allCases.reversed()

    static func titulo(_ r: Ritmo) -> String { "\(r.nombre), \(r.minutos) + \(Int(r.porJugada)) s" }

    private init(modelo: ModeloApp) { self.modelo = modelo }

    static func menu(_ modelo: ModeloApp) -> NSMenu {
        let quien = MenuReloj(modelo: modelo)
        let menu = NSMenu(title: "Reloj")
        for (i, r) in quien.opciones.enumerated() {
            let item = NSMenuItem(title: r.map { "\(titulo($0)) por jugada" } ?? "Sin reloj", action: #selector(elegir(_:)), keyEquivalent: "")
            item.target = quien
            // El menú no retiene a quien responde: lo guarda cada renglón.
            item.representedObject = quien
            item.tag = i
            item.state = modelo.ritmoElegido == r ? .on : .off
            item.toolTip = r.map(ayuda)
            menu.addItem(item)
        }
        return menu
    }

    @objc private func elegir(_ item: NSMenuItem) { modelo.elegirRitmo(opciones[item.tag]) }

    private static func ayuda(_ r: Ritmo) -> String {
        let comun = " Con reloj no se deshacen jugadas."
        switch r {
        case .clasico: return "Como en las Olimpiadas: 90 minutos para 40 jugadas y después 30 más, con 30 segundos por jugada." + comun
        case .rapido: return "Como en el Mundial de ajedrez rápido." + comun
        case .relampago: return "Como en el Mundial de relámpago." + comun
        }
    }
}
