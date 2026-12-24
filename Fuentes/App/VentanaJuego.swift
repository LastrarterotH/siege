import AppKit
import SwiftUI

/// La vista de la ventana, que además acepta el primer clic: un clic sobre la ventana sin foco ya mueve una pieza.
final class AnfitrionMesa: NSHostingView<VistaMesa> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Una ventana que ofrece sus teclas antes de repartirlas: así las flechas recorren el repaso sin que ningún control
/// tenga que estar elegido. Si `alTeclear` contesta que no era para él, la tecla sigue su camino de siempre.
final class VentanaConTeclas: NSWindow {
    var alTeclear: ((NSEvent) -> Bool)?

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, alTeclear?(event) == true { return }
        super.sendEvent(event)
    }
}

/// La ventana del juego: el castillo, la partida o el personaje sobre blanco, con la barra de título fundida en el fondo.
@MainActor
final class VentanaJuego: NSObject, NSWindowDelegate {
    /// El tamaño con que se abre la primera vez: un tablero de 600 puntos.
    nonisolated static let tamanoInicial = Disposicion.tamano(lado: 600)
    nonisolated static let tamanoMinimo = Disposicion.tamano(lado: Disposicion.ladoMinimo)

    let ventana: NSWindow
    private let modelo: ModeloApp
    /// La opción "Sonido" del menú: lleva su visto cuando están encendidos.
    private var opcionSonido: NSMenuItem?
    /// Quien busca versiones nuevas. Sin él (en la app de ejemplo), el menú no ofrece buscar.
    var actualizador: Actualizador? {
        didSet { opcionBuscarSolo?.state = (actualizador?.encendido ?? false) ? .on : .off }
    }
    private var opcionBuscarSolo: NSMenuItem?

    init(modelo: ModeloApp) {
        self.modelo = modelo
        let conTeclas = VentanaConTeclas(contentRect: NSRect(origin: .zero, size: Self.tamanoInicial),
                                         styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        conTeclas.alTeclear = { [weak modelo] evento in
            MainActor.assumeIsolated { modelo.map { Self.teclaDelRepaso(evento, en: $0) } ?? false }
        }
        ventana = conTeclas
        super.init()
        ventana.title = Marca.nombre
        ventana.titleVisibility = .hidden
        ventana.titlebarAppearsTransparent = true
        ventana.backgroundColor = .white
        ventana.appearance = NSAppearance(named: .aqua)
        ventana.isReleasedWhenClosed = false
        // Arrastrar una pieza no debe mover la ventana.
        ventana.isMovableByWindowBackground = false
        ventana.contentMinSize = Self.tamanoMinimo
        ventana.contentView = AnfitrionMesa(rootView: VistaMesa(modelo: modelo))
        ventana.setContentSize(Self.tamanoInicial)
        ventana.center()
        // La ventana recuerda dónde y de qué tamaño quedó.
        ventana.setFrameAutosaveName("mesa")
        ventana.delegate = self
    }

    func mostrar() {
        NSApp.activate(ignoringOtherApps: true)
        ventana.makeKeyAndOrderFront(nil)
    }

    // MARK: Teclas

    /// Las teclas del repaso: las flechas pasan de jugada y Esc lo cierra. Devuelve si la tecla era para el repaso.
    /// Fuera de él no toca ninguna: el nombre del personaje se escribe tranquilo.
    static func teclaDelRepaso(_ evento: NSEvent, en modelo: ModeloApp) -> Bool {
        guard modelo.enRepaso, let i = modelo.repasando,
              evento.modifierFlags.intersection([.command, .option, .control]).isEmpty else { return false }
        switch evento.keyCode {
        case 123: modelo.repasar(i - 1)             // flecha izquierda
        case 124: modelo.repasar(i + 1)             // flecha derecha
        case 53:                                    // Esc: primero cierra el porqué que esté abierto; si no hay, el repaso
            withAnimation(Diseno.cambio) {
                if modelo.explicada != nil { modelo.explicar(nil) } else { modelo.cerrarRepaso() }
            }
        default: return false
        }
        return true
    }

    // MARK: Menú

    /// Empezar de nuevo y deshacer son de la partida: desde el castillo o el personaje no hacen nada.
    @objc func nuevaPartida(_ sender: Any?) {
        guard modelo.lugar == .partida else { return }
        withAnimation(Diseno.deslizar) { modelo.pedirNueva() }
    }
    @objc func deshacer(_ sender: Any?) {
        guard modelo.lugar == .partida else { return }
        withAnimation(Diseno.deslizar) { modelo.deshacer() }
    }
    /// Abre el repaso de la partida terminada, si el motor ya la miró.
    @objc func repasar(_ sender: Any?) {
        guard modelo.lugar == .partida else { return }
        withAnimation(Diseno.cambio) { modelo.abrirRepaso() }
    }
    @objc func irAlCastillo(_ sender: Any?) {
        withAnimation(Diseno.cambio) {
            if modelo.lugar == .personaje { modelo.cerrarPersonaje() }
            modelo.irAlCastillo()
        }
    }
    @objc func irAPersonaje(_ sender: Any?) { withAnimation(Diseno.cambio) { modelo.irAPersonaje() } }
    /// Enciende o apaga los sonidos. Al encenderlos suena uno, para saber cómo son.
    @objc func alternarSonido(_ sender: Any?) {
        modelo.alternarSonido()
        opcionSonido?.state = modelo.sonido ? .on : .off
    }

    @objc func buscarActualizaciones(_ sender: Any?) { actualizador?.revisar(aMano: true) }
    /// Enciende o apaga la búsqueda sola de versiones nuevas.
    @objc func alternarBuscarSolo(_ sender: Any?) {
        guard let actualizador else { return }
        actualizador.encendido.toggle()
        opcionBuscarSolo?.state = actualizador.encendido ? .on : .off
        if actualizador.encendido { actualizador.revisar(aMano: false) }
    }

    /// El menú de la barra: lo mismo que se puede hacer en el panel, con sus atajos.
    func menu() -> NSMenu {
        let barra = NSMenu()
        func tema(_ titulo: String, _ items: [NSMenuItem]) {
            let m = NSMenu(title: titulo)
            m.autoenablesItems = false
            for i in items { m.addItem(i) }
            let i = NSMenuItem(title: titulo, action: nil, keyEquivalent: "")
            i.submenu = m
            barra.addItem(i)
        }
        func item(_ titulo: String, _ accion: Selector?, _ tecla: String = "", destino: AnyObject? = nil,
                  con mascara: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let i = NSMenuItem(title: titulo, action: accion, keyEquivalent: tecla)
            i.keyEquivalentModifierMask = mascara
            i.target = destino
            return i
        }
        let buscarSolo = item("Buscar actualizaciones solo", #selector(alternarBuscarSolo(_:)), destino: self)
        opcionBuscarSolo = buscarSolo
        buscarSolo.state = (actualizador?.encendido ?? false) ? .on : .off
        let buscar = item("Buscar actualizaciones…", #selector(buscarActualizaciones(_:)), destino: self)
        buscar.isEnabled = actualizador != nil
        buscarSolo.isEnabled = actualizador != nil
        tema(Marca.nombre, [
            buscar,
            buscarSolo,
            .separator(),
            item("Ocultar \(Marca.nombre)", #selector(NSApplication.hide(_:)), "h"),
            item("Ocultar otras", #selector(NSApplication.hideOtherApplications(_:)), "h", con: [.command, .option]),
            .separator(),
            item("Salir de \(Marca.nombre)", #selector(NSApplication.terminate(_:)), "q"),
        ])
        let sonido = item("Sonido", #selector(alternarSonido(_:)), destino: self)
        sonido.state = modelo.sonido ? .on : .off
        opcionSonido = sonido
        tema("Partida", [
            item("Empezar de nuevo", #selector(nuevaPartida(_:)), "n", destino: self),
            item("Deshacer jugada", #selector(deshacer(_:)), "z", destino: self),
            item("Repasar la partida", #selector(repasar(_:)), "r", destino: self),
            .separator(),
            item("Ir al castillo", #selector(irAlCastillo(_:)), "1", destino: self),
            item("Mi personaje", #selector(irAPersonaje(_:)), "2", destino: self),
            .separator(),
            sonido,
        ])
        tema("Ventana", [
            item("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Cerrar", #selector(NSWindow.performClose(_:)), "w"),
        ])
        return barra
    }
}
