import Foundation

// Quién juega: sus puntos, lo que compró para su personaje, lo que lleva puesto y a quiénes ya venció.

enum Categoria: String, Codable, CaseIterable {
    case sombrero, lentes, capa, vello, tinte, ropa
}

/// Algo que se le puede poner al personaje.
struct Articulo: Equatable, Identifiable {
    let id: String
    let nombre: String
    let categoria: Categoria
    let precio: Int
    /// Si no es nil, no se compra: se gana al vencer a ese nivel.
    let premioDeNivel: Int?
}

struct Perfil: Equatable, Codable {
    var nombre: String
    private(set) var puntos: Int
    private(set) var comprados: Set<String>
    /// Lo que lleva puesto, uno por categoría.
    private(set) var puestos: [Categoria: String]
    /// Los niveles de rivales ya vencidos.
    private(set) var vencidos: Set<Int>
    private(set) var partidas: Int
    private(set) var victorias: Int
    /// Los retos logrados alguna vez, por su identificador: una estrella por cada uno.
    private(set) var estrellas: Set<String>
    /// El último día en que cumplió el reto del día, contado como `Dia.numero`.
    private(set) var diaCumplido: Int?
    /// Cuántos días seguidos lleva cumpliendo el reto del día, hasta `diaCumplido`.
    private(set) var rachaDias: Int
    /// La racha más larga que ha tenido.
    private(set) var mejorRacha: Int
    /// Las medallas que se ganan en una partida (dar jaque, capturar la dama...). Las que salen de contar
    /// (partidas, victorias, rivales vencidos) no se guardan: se miran en el perfil. Ver `medallas`.
    private(set) var medallasDeJuego: Set<String>

    init(nombre: String) {
        self.nombre = nombre
        puntos = 0
        comprados = []
        puestos = [:]
        vencidos = []
        partidas = 0
        victorias = 0
        estrellas = []
        diaCumplido = nil
        rachaDias = 0
        mejorRacha = 0
        medallasDeJuego = []
    }

    mutating func sumar(_ puntos: Int) { self.puntos += puntos }

    func tiene(_ a: Articulo) -> Bool { comprados.contains(a.id) }

    func puedeComprar(_ a: Articulo) -> Bool { a.premioDeNivel == nil && !tiene(a) && puntos >= a.precio }

    /// Lo compra si puede: descuenta el precio y lo guarda, pero no se lo pone.
    @discardableResult
    mutating func comprar(_ a: Articulo) -> Bool {
        guard puedeComprar(a) else { return false }
        puntos -= a.precio
        comprados.insert(a.id)
        return true
    }

    /// Un premio se guarda sin cobrar.
    mutating func ganarPremio(_ a: Articulo) { comprados.insert(a.id) }

    /// Se lo pone, y reemplaza lo que llevaba en esa categoría. Solo si lo tiene.
    @discardableResult
    mutating func poner(_ a: Articulo) -> Bool {
        guard tiene(a) else { return false }
        puestos[a.categoria] = a.id
        return true
    }

    mutating func quitar(_ c: Categoria) { puestos[c] = nil }

    func puesto(_ c: Categoria) -> String? { puestos[c] }

    mutating func registrar(partidaGanada: Bool, nivel: Int) {
        partidas += 1
        if partidaGanada {
            victorias += 1
            vencidos.insert(nivel)
        }
    }

    /// El nivel más alto que se puede jugar: uno más que el mayor vencido, entre 1 y 8.
    var nivelAbierto: Int { min(8, max(1, (vencidos.max() ?? 0) + 1)) }

    func abierto(_ nivel: Int) -> Bool { nivel <= nivelAbierto }

    // MARK: Estrellas

    /// Guarda la estrella de un reto. Devuelve si era nueva.
    @discardableResult
    mutating func ganarEstrella(_ reto: Reto) -> Bool { estrellas.insert(reto.id).inserted }

    func tieneEstrella(_ reto: Reto) -> Bool { estrellas.contains(reto.id) }

    /// Cuántas estrellas tiene de ese rival, de 0 a 3.
    func estrellas(deNivel nivel: Int) -> Int { Retos.de(nivel: nivel).filter(tieneEstrella).count }

    /// Todas sus estrellas. Solo cuentan las de retos que existen.
    var totalDeEstrellas: Int { Retos.todos.filter(tieneEstrella).count }

    var rango: Rango { Rango.con(estrellas: totalDeEstrellas) }

    // MARK: El reto del día

    func cumplioElDia(_ hoy: Int) -> Bool { diaCumplido == hoy }

    /// Los días seguidos que lleva al día de hoy. Si ayer no lo cumplió ni hoy tampoco, la racha se cortó: cero.
    func racha(hoy: Int) -> Int {
        guard let d = diaCumplido, d <= hoy, hoy - d <= 1 else { return 0 }
        return rachaDias
    }

    /// Anota el reto del día como cumplido. Devuelve si es la primera vez hoy.
    @discardableResult
    mutating func cumplirElDia(_ hoy: Int) -> Bool {
        guard diaCumplido != hoy else { return false }
        rachaDias = racha(hoy: hoy) + 1
        mejorRacha = max(mejorRacha, rachaDias)
        diaCumplido = hoy
        return true
    }

    // MARK: Medallas

    /// Guarda una medalla de las que se ganan jugando. Devuelve si era nueva.
    @discardableResult
    mutating func ganarMedalla(_ id: String) -> Bool { medallasDeJuego.insert(id).inserted }

    /// Todas las medallas que tiene: las ganadas jugando y las que salen de contar.
    var medallas: Set<String> {
        var todas = medallasDeJuego.intersection(Set(Medallas.todas.map(\.id)))
        for m in Medallas.todas {
            if case .cuenta(let llego) = m.como, llego(self) { todas.insert(m.id) }
        }
        return todas
    }

    func tieneMedalla(_ m: Medalla) -> Bool { medallas.contains(m.id) }

    // MARK: Guardar

    private enum Claves: String, CodingKey {
        case nombre, puntos, comprados, puestos, vencidos, partidas, victorias, estrellas
        case diaCumplido, rachaDias, mejorRacha, medallas
    }

    /// Los datos para guardar en disco (JSON).
    var datos: Data? {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return try? e.encode(self)
    }

    init?(datos: Data) {
        guard let p = try? JSONDecoder().decode(Perfil.self, from: datos) else { return nil }
        self = p
    }

    /// Tolera claves que falten: un perfil guardado con una versión vieja sigue abriendo.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Claves.self)
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        puntos = try c.decodeIfPresent(Int.self, forKey: .puntos) ?? 0
        comprados = try c.decodeIfPresent(Set<String>.self, forKey: .comprados) ?? []
        vencidos = try c.decodeIfPresent(Set<Int>.self, forKey: .vencidos) ?? []
        partidas = try c.decodeIfPresent(Int.self, forKey: .partidas) ?? 0
        victorias = try c.decodeIfPresent(Int.self, forKey: .victorias) ?? 0
        estrellas = try c.decodeIfPresent(Set<String>.self, forKey: .estrellas) ?? []
        diaCumplido = try c.decodeIfPresent(Int.self, forKey: .diaCumplido)
        rachaDias = try c.decodeIfPresent(Int.self, forKey: .rachaDias) ?? 0
        mejorRacha = try c.decodeIfPresent(Int.self, forKey: .mejorRacha) ?? 0
        medallasDeJuego = try c.decodeIfPresent(Set<String>.self, forKey: .medallas) ?? []
        // Las categorías se guardan por nombre; una que ya no exista se ignora.
        var puestos: [Categoria: String] = [:]
        for (clave, id) in try c.decodeIfPresent([String: String].self, forKey: .puestos) ?? [:] {
            if let categoria = Categoria(rawValue: clave) { puestos[categoria] = id }
        }
        self.puestos = puestos
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Claves.self)
        try c.encode(nombre, forKey: .nombre)
        try c.encode(puntos, forKey: .puntos)
        try c.encode(comprados.sorted(), forKey: .comprados)
        try c.encode(Dictionary(uniqueKeysWithValues: puestos.map { ($0.key.rawValue, $0.value) }), forKey: .puestos)
        try c.encode(vencidos.sorted(), forKey: .vencidos)
        try c.encode(partidas, forKey: .partidas)
        try c.encode(victorias, forKey: .victorias)
        try c.encode(estrellas.sorted(), forKey: .estrellas)
        try c.encodeIfPresent(diaCumplido, forKey: .diaCumplido)
        try c.encode(rachaDias, forKey: .rachaDias)
        try c.encode(mejorRacha, forKey: .mejorRacha)
        try c.encode(medallasDeJuego.sorted(), forKey: .medallas)
    }
}
