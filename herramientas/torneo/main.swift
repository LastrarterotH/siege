// Partidas entre dos niveles del rival, para comprobar que el más alto gana y medir cuánto regala cada uno.
// Se compila junto con Fuentes/Nucleo (ver herramientas/torneo.sh).
//
//   torneo <nivel A> <nivel B> <partidas> [semilla] [--juez]
//
// Un nivel es su número (1 a 8) o una receta: s:<profundidad>:<candidatas>:<temperatura>, e:<elo>:<ms> o p:<ms>.
//
// Con --juez, un tercer motor a profundidad 10 evalúa cada jugada: cuenta como "regalo" la que pierde 300 puntos
// o más (una pieza menor) y como "error" la que pierde 100 o más (un peón).
import Foundation

setvbuf(stdout, nil, _IOLBF, 0)
var argumentos = Array(CommandLine.arguments.dropFirst())
let conJuez = argumentos.contains("--juez")
argumentos.removeAll { $0 == "--juez" }
/// Un nivel desde su número (1 a 8) o desde una receta para probar ajustes sin tocar la app:
///   s:<profundidad>:<candidatas>:<temperatura>   sorteo
///   e:<elo>:<ms>                                 Stockfish limitado
///   p:<ms>                                       Stockfish a toda su fuerza
func nivel(de texto: String) -> Nivel? {
    if let n = Int(texto) { return (1...Nivel.todos.count).contains(n) ? Nivel.numero(n) : nil }
    let t = texto.split(separator: ":").map(String.init)
    switch (t.first, t.count) {
    case ("s", 4):
        guard let prof = Int(t[1]), let cand = Int(t[2]), let temp = Double(t[3]) else { return nil }
        return Nivel(numero: 0, nombre: texto, modo: .sorteo(profundidad: prof, candidatas: cand, temperatura: temp))
    case ("e", 3):
        guard let elo = Int(t[1]), let ms = Int(t[2]) else { return nil }
        return Nivel(numero: 0, nombre: texto, modo: .elo(elo, ms: ms))
    case ("p", 2):
        guard let ms = Int(t[1]) else { return nil }
        return Nivel(numero: 0, nombre: texto, modo: .pleno(ms: ms))
    default: return nil
    }
}

guard argumentos.count >= 3, let nivelA = nivel(de: argumentos[0]), let nivelB = nivel(de: argumentos[1]),
      let partidas = Int(argumentos[2]), partidas > 0 else {
    FileHandle.standardError.write(Data("uso: torneo <nivel A> <nivel B> <partidas> [semilla] [--juez]\n".utf8))
    exit(64)
}
let a = argumentos[0], b = argumentos[1]
let semilla = argumentos.count > 3 ? UInt64(argumentos[3]) ?? 1 : 1

struct Azar: RandomNumberGenerator {
    private var estado: UInt64
    init(semilla: UInt64) { estado = semilla }
    mutating func next() -> UInt64 {
        estado &+= 0x9E37_79B9_7F4A_7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

let rutas = ["Recursos/Motor/stockfish", "/opt/homebrew/opt/stockfish/bin/stockfish"]
guard let ruta = rutas.map({ URL(fileURLWithPath: $0) }).first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) else {
    FileHandle.standardError.write(Data("No encontré Stockfish (ver herramientas/motor.sh).\n".utf8))
    exit(1)
}

/// Lo que se cuenta de un nivel a lo largo del torneo.
struct Cuenta {
    var jugadas = 0, regalos = 0, errores = 0
}

do {
    let motores = [try Motor(ruta: ruta, hilos: 1, memoriaMB: 16), try Motor(ruta: ruta, hilos: 1, memoriaMB: 16)]
    let juez = conJuez ? try Motor(ruta: ruta, hilos: 1, memoriaMB: 16) : nil
    let niveles = [nivelA, nivelB]
    let nivelJuez = Nivel(numero: 0, nombre: "juez", modo: .sorteo(profundidad: 10, candidatas: 1, temperatura: 1))
    var azar = Azar(semilla: semilla)
    var ganadas = [0, 0], tablas = 0, medias = 0
    var cuentas = [Cuenta(), Cuenta()]

    /// El puntaje de la posición para quien mueve, según el juez, acotado a más o menos diez peones.
    func evaluar(_ jugadas: [String]) throws -> Int {
        guard let juez else { return 0 }
        let e = try juez.pensar(fen: Posicion.fenInicial, jugadas: jugadas, nivel: nivelJuez, dado: { 0 })
        return max(-1000, min(1000, e.candidatas.first?.puntaje ?? 0))
    }

    for n in 0..<partidas {
        // El jugador 0 (nivel A) lleva blancas en las partidas pares.
        let blancas = n % 2
        var partida = Partida()
        for m in motores { try m.nuevaPartida() }
        try juez?.nuevaPartida()
        while partida.enCurso, partida.jugadas.count < 400 {
            let quien = partida.actual.turno == .blancas ? blancas : 1 - blancas
            let hechas = partida.jugadas.map(\.uci)
            let antes = conJuez ? try evaluar(hechas) : 0
            let e = try motores[quien].pensar(fen: Posicion.fenInicial, jugadas: hechas, nivel: niveles[quien],
                                              dado: { Double.random(in: 0..<1, using: &azar) })
            guard let j = Jugada(uci: e.jugada), partida.jugar(j) else {
                FileHandle.standardError.write(Data("jugada ilegal de nivel \([a, b][quien]): \(e.jugada) en \(partida.actual.fen)\n".utf8))
                exit(1)
            }
            cuentas[quien].jugadas += 1
            if conJuez {
                let despues: Int
                switch partida.final {
                case .mate: despues = 1000
                case .some: despues = 0
                case nil: despues = -(try evaluar(hechas + [e.jugada]))
                }
                let perdida = antes - despues
                if perdida >= 300 { cuentas[quien].regalos += 1 }
                if perdida >= 100 { cuentas[quien].errores += 1 }
            }
        }
        medias += partida.jugadas.count
        switch partida.final {
        case .mate(let ganador): ganadas[ganador == .blancas ? blancas : 1 - blancas] += 1
        default: tablas += 1
        }
    }
    let puntos = Double(ganadas[1]) + Double(tablas) / 2
    let porciento = Int((100 * puntos / Double(partidas)).rounded())
    print("nivel \(b) contra nivel \(a), \(partidas) partidas: gana \(ganadas[1]), tablas \(tablas), pierde \(ganadas[0])"
          + " (\(porciento) % de los puntos para el \(b)); \(medias / partidas) medias jugadas por partida")
    if conJuez {
        for i in 0..<2 where cuentas[i].jugadas > 0 {
            let c = cuentas[i]
            let cada = c.regalos > 0 ? String(format: "uno cada %.0f jugadas", Double(c.jugadas) / Double(c.regalos)) : "ninguno"
            let errores = String(format: "%.0f %%", 100 * Double(c.errores) / Double(c.jugadas))
            print("  nivel \([a, b][i]): regalos de pieza \(cada); pierde un peón o más en el \(errores) de sus jugadas")
        }
    }
    for m in motores { m.cerrar() }
    juez?.cerrar()
} catch {
    FileHandle.standardError.write(Data("torneo: \(error)\n".utf8))
    exit(1)
}
