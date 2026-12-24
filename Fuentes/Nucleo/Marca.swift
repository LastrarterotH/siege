/// Identidad de la app: el único lugar donde vive el nombre que ve la persona.
enum Marca {
    static let nombre = "Siege"
    static let version = "1.3"
    static let bundleID = "local.siege"
    static let frase = "Ajedrez contra un rival a tu medida."
}

/// La autoría: la que muestra la bienvenida.
enum Creditos {
    static let direccion = "Dirección: Luis Lastra"
    static let desarrollo = "Desarrollo: Claude (Anthropic)"
    static let motor = "Rival: Stockfish, software libre (GPLv3)"
}

/// Tiempos de la tarjeta de bienvenida, los mismos de Seer, Scour y Soothe.
enum Bienvenida {
    static let entrada = 0.35
    static let visible = 5.0
    static let salida = 0.3
    static let escalaEntrada = 0.97
    static let escalaSalida = 0.98
    /// Cuánto tarda el brillo en cruzar la tarjeta, y cuándo empieza cada pasada (segundos desde que aparece).
    static let brilloDuracion = 1.3
    static let brillos = [0.5, 3.0]
    /// Inclinación de la banda respecto de la vertical.
    static let brilloGrados = 28.0
}
