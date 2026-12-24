// Juega partidas de muestra entre dos niveles y las repasa, para ver qué dice el repaso de una partida real.
//   repaso <nivel persona> <nivel rival> <semilla> [partidas] [--detalle] [--busca] [--globos]
// La persona lleva blancas. Con --detalle escribe jugada por jugada, con lo que vio el motor y los globos del tablero.
// Con --globos no escribe las partidas: al final cuenta cuántas veces salió cada globo y cuántas jugadas quedaron sin ninguno.
// Con --busca solo muestra las partidas que sirven de ejemplo: gana la persona, en 20 a 42 jugadas, con una genial y algún error.
import Foundation

setvbuf(stdout, nil, _IOLBF, 0)
var argumentos = Array(CommandLine.arguments.dropFirst())
let detalle = argumentos.contains("--detalle")
let busca = argumentos.contains("--busca")
let globos = argumentos.contains("--globos")
argumentos.removeAll { $0 == "--detalle" || $0 == "--busca" || $0 == "--globos" }
/// Cuántas veces salió cada globo, y cuántas jugadas llevaron cero, uno, dos o tres.
var veces: [String: Int] = [:]
var porCantidad = [0, 0, 0, 0]

func nivel(de texto: String) -> Nivel? {
    if let n = Int(texto) { return (1...Nivel.todos.count).contains(n) ? Nivel.numero(n) : nil }
    let t = texto.split(separator: ":").map(String.init)
    if t.first == "s", t.count == 4, let prof = Int(t[1]), let cand = Int(t[2]), let temp = Double(t[3]) {
        return Nivel(numero: 0, nombre: texto, modo: .sorteo(profundidad: prof, candidatas: cand, temperatura: temp))
    }
    return nil
}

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

guard argumentos.count >= 3, let persona = nivel(de: argumentos[0]), let rival = nivel(de: argumentos[1]),
      let semilla = UInt64(argumentos[2]) else {
    FileHandle.standardError.write(Data("uso: repaso <nivel persona> <nivel rival> <semilla> [partidas] [--detalle]\n".utf8))
    exit(64)
}
let partidas = argumentos.count > 3 ? Int(argumentos[3]) ?? 1 : 1
let ruta = URL(fileURLWithPath: "Recursos/Motor/stockfish")

do {
    let motores = [try Motor(ruta: ruta, hilos: 1, memoriaMB: 16), try Motor(ruta: ruta, hilos: 1, memoriaMB: 16)]
    let juez = try Motor(ruta: ruta, hilos: 1, memoriaMB: 64)
    for k in 0..<partidas {
        var azar = Azar(semilla: semilla + UInt64(k))
        var partida = Partida()
        for m in motores { try m.nuevaPartida() }
        while partida.enCurso, partida.jugadas.count < 300 {
            let quien = partida.actual.turno == .blancas ? 0 : 1
            let e = try motores[quien].pensar(fen: Posicion.fenInicial, jugadas: partida.jugadas.map(\.uci),
                                              nivel: quien == 0 ? persona : rival, dado: { Double.random(in: 0..<1, using: &azar) })
            guard let j = Jugada(uci: e.jugada), partida.jugar(j) else { fatalError("jugada ilegal \(e.jugada)") }
        }
        try juez.nuevaPartida()
        let inicio = Date()
        guard let vistazos = try juez.repasar(partida) else { continue }
        let tardo = Date().timeIntervalSince(inicio)
        guard let repaso = Repaso.armar(partida: partida, vistazos: vistazos, humano: .blancas, rival: "Pipo") else { continue }
        let final: String
        switch partida.final {
        case .mate(let g): final = g == .blancas ? "gana la persona" : "gana el rival"
        case .none: final = "sin terminar"
        default: final = "tablas"
        }
        func cuentas(_ b: Bando) -> String {
            Calidad.allCases.map { "\($0.nombre) \(repaso.cuenta($0, de: b))" }.joined(separator: ", ")
        }
        for r in repaso.jugadas {
            porCantidad[min(3, r.notas.count)] += 1
            for nota in r.notas { veces[nota.texto, default: 0] += 1 }
        }
        if globos { continue }
        if busca {
            let n = partida.jugadas.count
            let gano: Bool = { if case .mate(let g) = partida.final { return g == .blancas }; return false }()
            guard gano, n >= 40, n <= 84, repaso.cuenta(.genial, de: .blancas) >= 1,
                  repaso.cuenta(.grave, de: .blancas) + repaso.cuenta(.error, de: .blancas) >= 1 else { continue }
        }
        print("semilla \(semilla + UInt64(k)): \(final), \(partida.jugadas.count) medias jugadas, repaso en \(String(format: "%.1f", tardo)) s")
        print("  persona: \(cuentas(.blancas))")
        print("  rival:   \(cuentas(.negras))")
        for i in repaso.momentos {
            let r = repaso.jugadas[i]
            print("  momento \(i / 2 + 1). \(r.anotada) [\(r.calidad.nombre)] \(r.frase)")
        }
        if detalle {
            print("  uci: \(partida.jugadas.map(\.uci).joined(separator: " "))")
            for r in repaso.jugadas {
                let n = r.indice / 2 + 1
                let quien = r.bando == .blancas ? "\(n)." : "\(n)…"
                let v = vistazos[r.indice]
                print("  \(quien.padding(toLength: 5, withPad: " ", startingAt: 0))\(r.anotada.padding(toLength: 9, withPad: " ", startingAt: 0))"
                      + "\(r.calidad.nombre.padding(toLength: 13, withPad: " ", startingAt: 0))"
                      + String(format: "%4.0f%% m%3.0f  ", r.perdida * 100, r.merito * 100)
                      + "[\(v.puntaje)/\(v.segunda.map(String.init) ?? "-")] \(r.frase)")
                for nota in r.notas {
                    let tono = nota.tono == .idea ? "idea" : (nota.tono == .peligro ? "peligro" : "dato")
                    let flecha = nota.flecha.map { " (flecha \($0.uci))" } ?? ""
                    print("           globo en \(nota.casilla.nombre), \(tono): \(nota.texto)\(flecha)")
                }
            }
            print("  ventaja: \(repaso.ventaja.map { String(Int(($0 * 100).rounded())) }.joined(separator: " "))")
        }
    }
    if globos {
        let jugadas = porCantidad.reduce(0, +)
        print("\(partidas) partidas, \(jugadas) jugadas")
        for (n, cuantas) in porCantidad.enumerated() {
            print("  con \(n) globos: \(cuantas) (\(jugadas > 0 ? 100 * cuantas / jugadas : 0) %)")
        }
        for (texto, n) in veces.sorted(by: { ($0.value, $1.key) > ($1.value, $0.key) }) {
            print("  \(String(n).padding(toLength: 6, withPad: " ", startingAt: 0))\(texto)")
        }
    }
    for m in motores { m.cerrar() }
    juez.cerrar()
} catch {
    FileHandle.standardError.write(Data("repaso: \(error)\n".utf8))
    exit(1)
}
