import Foundation

// Arnés mínimo de pruebas: sin dependencias, el mismo de Seer, Scour y Soothe.

var fallos = 0, total = 0

struct Falla: Error, CustomStringConvertible {
    var description: String
}

func prueba(_ nombre: String, _ cuerpo: () throws -> Void) {
    total += 1
    do {
        try cuerpo()
        print("  ok    \(nombre)")
    } catch {
        fallos += 1
        print("  FALLA \(nombre): \(error)")
    }
}

func esperar(_ condicion: @autoclosure () throws -> Bool, _ mensaje: @autoclosure () -> String = "", linea: Int = #line) throws {
    if !(try condicion()) {
        let m = mensaje()
        throw Falla(description: "línea \(linea)" + (m.isEmpty ? "" : ": " + m))
    }
}

func igual<T: Equatable>(_ a: T, _ b: T, linea: Int = #line) throws {
    if a != b { throw Falla(description: "línea \(linea): \(a) no es \(b)") }
}

func cerca(_ a: Double, _ b: Double, _ tolerancia: Double, linea: Int = #line) throws {
    if !(abs(a - b) <= tolerancia) { throw Falla(description: "línea \(linea): \(a) no está a \(tolerancia) de \(b)") }
}

/// Una posición desde su FEN, o falla la prueba.
func posicion(_ fen: String, linea: Int = #line) throws -> Posicion {
    guard let p = Posicion(fen: fen) else { throw Falla(description: "línea \(linea): no pude leer \(fen)") }
    return p
}

/// Una jugada desde su texto ("e2e4"), o falla la prueba.
func jugada(_ uci: String, linea: Int = #line) throws -> Jugada {
    guard let j = Jugada(uci: uci) else { throw Falla(description: "línea \(linea): no pude leer \(uci)") }
    return j
}

func casilla(_ nombre: String, linea: Int = #line) throws -> Casilla {
    guard let c = Casilla(nombre) else { throw Falla(description: "línea \(linea): no pude leer \(nombre)") }
    return c
}

/// Números al azar que salen iguales cada vez (SplitMix64).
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
