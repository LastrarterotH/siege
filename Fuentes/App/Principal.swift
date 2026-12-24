import AppKit

@main
enum Principal {
    static func main() {
        let a = Array(CommandLine.arguments.dropFirst())
        // Muestras dibujadas: antes que todo, sin ventana ni motor.
        if a.first == "--dibujar" { dibujar(Array(a.dropFirst())); return }
        // Ensayo de una partida con gestos: sin mouse y sin guardar nada.
        if a.first == "--gestos" { gestos(); return }
        // Prueba de la actualización sin red: pone la app de un zip en lugar de otra, como lo haría el botón.
        // Uso: Siege --probar-actualizacion <Siege.zip> <versión del zip> <Siege.app que se reemplaza>
        if a.first == "--probar-actualizacion", a.count == 4 {
            switch Actualizador.ponerEnLugar(zip: URL(fileURLWithPath: a[1]), version: a[2], en: URL(fileURLWithPath: a[3]), borrarZip: false) {
            case .success(let app): print("Reemplazada: \(app.path)"); exit(0)
            case .failure(let falla): print("Falló: \(falla.texto)"); exit(1)
            }
        }
        // Una partida de ejemplo ya terminada, para mirar el repaso sin jugar una entera. No guarda nada.
        jugar(muestra: a.first == "--repaso")
    }

    // MARK: La app

    static var modeloVivo: ModeloApp?
    static var juegoVivo: VentanaJuego?
    static var rivalVivo: Rival?
    static var bienvenidaViva: VentanaBienvenida?
    static var delegadoVivo: DelegadoApp?
    static var actualizadorVivo: Actualizador?

    /// La app de siempre: una ventana con el castillo, la partida o el personaje. Retoma donde quedó la persona.
    /// Con `muestra`, en vez de lo guardado trae una partida de ejemplo recién terminada, y no guarda nada.
    static func jugar(muestra: Bool = false) {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        MainActor.assumeIsolated {
            // Una sola a la vez: si ya hay otra abierta, esta la trae al frente y se va.
            let yo = NSRunningApplication.current
            if let otra = NSRunningApplication.runningApplications(withBundleIdentifier: Marca.bundleID).first(where: { $0 != yo }) {
                otra.activate()
                exit(0)
            }
            let guardado = Preferencias.cargar(de: .standard)
            let rival = Rival.rutaDelMotor().map { Rival(ruta: $0) }
            let modelo = muestra ? ModeloApp(muestraCon: guardado, rival: rival)
                                 : ModeloApp(guardado: guardado, rival: rival, guardarEn: .standard)
            let juego = VentanaJuego(modelo: modelo)
            // La app que se abre con `--repaso` no busca versiones: es para mirar, no para quedarse.
            let actualizador = Actualizador(modelo: modelo, ventana: juego.ventana)
            if !muestra { actualizadorVivo = actualizador; juego.actualizador = actualizador }
            let bienvenida = VentanaBienvenida()
            // Un clic en el ícono del Dock durante la bienvenida la cierra, y con eso aparece el juego.
            let delegado = DelegadoApp(alReabrir: { bienvenida.abierta ? bienvenida.cerrar() : juego.mostrar() },
                                       alSalir: { modelo.guardarReloj(); rival?.cerrar() })
            modeloVivo = modelo
            juegoVivo = juego
            rivalVivo = rival
            delegadoVivo = delegado
            app.delegate = delegado
            app.mainMenu = juego.menu()
            modelo.arrancar()
            if muestra { modelo.mostrarCierre() }

            // Primero la bienvenida, sola. La ventana del juego aparece cuando la bienvenida se va: así no queda
            // una ventana detrás que se pueda tocar mientras tanto.
            bienvenidaViva = bienvenida
            bienvenida.alCerrar = {
                juego.mostrar()
                modelo.empezarReloj()
                if !muestra { actualizador.empezar() }
            }
            NSApp.activate(ignoringOtherApps: true)
            bienvenida.mostrar(sobre: juego.ventana)
        }
        app.run()
    }

    // MARK: Muestras y ensayo

    /// `--dibujar <carpeta>`: escribe en PNG la ventana en cada momento de una partida, la bienvenida, el ícono y las piezas.
    static func dibujar(_ a: [String]) {
        guard let destino = a.first else {
            FileHandle.standardError.write(Data("Uso: Siege --dibujar <carpeta>\n".utf8))
            exit(64)
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        MainActor.assumeIsolated {
            do {
                let escritos = try Muestras.dibujar(en: URL(fileURLWithPath: destino, isDirectory: true))
                for u in escritos { print("Dibujé \(u.path)") }
            } catch {
                FileHandle.standardError.write(Data("No pude dibujar: \(error)\n".utf8))
                exit(1)
            }
        }
        exit(0)
    }

    /// `--gestos`: la app se manda a sí misma clics y arrastres sobre su tablero, juega contra el motor y comprueba qué pasó.
    static func gestos() {
        NSApplication.shared.setActivationPolicy(.accessory)
        let bien = MainActor.assumeIsolated { EnsayoGestos.correr() }
        exit(bien ? 0 : 1)
    }
}

/// Lo que la app responde al sistema.
final class DelegadoApp: NSObject, NSApplicationDelegate {
    private let alReabrir: () -> Void
    private let alSalir: () -> Void

    init(alReabrir: @escaping () -> Void, alSalir: @escaping () -> Void) {
        self.alReabrir = alReabrir
        self.alSalir = alSalir
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MainActor.assumeIsolated { alReabrir() }
        return false
    }

    /// Cerrar la ventana cierra la app: la partida queda guardada y se retoma al volver.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) { alSalir() }
}
