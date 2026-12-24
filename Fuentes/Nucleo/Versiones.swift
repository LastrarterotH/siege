import Foundation

// Las versiones publicadas de Siege: dónde se pregunta, cómo se comparan los números y cómo se lee la respuesta.
// Aquí no hay red ni interfaz: se prueba solo.

enum Versiones {
    /// El repositorio público donde se publica cada versión, con Siege.zip adjunto.
    static let repositorio = "LastrarterotH/siege"
    static let urlUltima = URL(string: "https://api.github.com/repos/\(repositorio)/releases/latest")!
    static let paginaVersiones = URL(string: "https://github.com/\(repositorio)/releases")!
    /// El archivo que trae la app en cada versión.
    static let archivo = "Siege.zip"
    /// Cada cuánto se pregunta, como máximo, cuando se busca solo.
    static let intervalo: TimeInterval = 24 * 60 * 60

    /// Los números de una versión: "v1.6.2" o "1.6" → [1, 6, 2] / [1, 6]. nil si no es una versión.
    static func partes(_ s: String) -> [Int]? {
        var t = s.trimmingCharacters(in: .whitespaces)
        if t.hasPrefix("v") || t.hasPrefix("V") { t.removeFirst() }
        let partes = t.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !partes.isEmpty, partes.count <= 4, partes.allSatisfy({ $0 != nil && $0! >= 0 }) else { return nil }
        return partes.map { $0! }
    }

    /// Si `publicada` es más nueva que `actual` (1.10 es más nueva que 1.9; 1.5 y 1.5.0 son la misma).
    static func esMasNueva(_ publicada: String, que actual: String) -> Bool {
        guard let a = partes(publicada), let b = partes(actual) else { return false }
        for k in 0..<max(a.count, b.count) {
            let x = k < a.count ? a[k] : 0, y = k < b.count ? b[k] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// Lee la respuesta de GitHub. La página y la descarga tienen que ser de este repositorio en github.com: lo que se
    /// baja nunca viene de otro lado. nil si no se entiende, si es un borrador o una versión preliminar, o si no trae
    /// el archivo de la app.
    static func leer(_ datos: Data) -> VersionPublicada? {
        guard let o = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
              let etiqueta = o["tag_name"] as? String, let pagina = (o["html_url"] as? String).flatMap(URL.init(string:)),
              esDelRepositorio(pagina, carpeta: "releases/"), partes(etiqueta) != nil else { return nil }
        if (o["draft"] as? Bool) == true || (o["prerelease"] as? Bool) == true { return nil }
        let adjuntos = o["assets"] as? [[String: Any]] ?? []
        guard let adjunto = adjuntos.first(where: { ($0["name"] as? String) == archivo }),
              let descarga = (adjunto["browser_download_url"] as? String).flatMap(URL.init(string:)),
              esDelRepositorio(descarga, carpeta: "releases/download/") else { return nil }
        var numero = etiqueta
        if numero.hasPrefix("v") || numero.hasPrefix("V") { numero.removeFirst() }
        return VersionPublicada(numero: numero, pagina: pagina, descarga: descarga, notas: (o["body"] as? String) ?? "")
    }

    private static func esDelRepositorio(_ url: URL, carpeta: String) -> Bool {
        url.scheme == "https" && url.host == "github.com" && url.path.hasPrefix("/\(repositorio)/\(carpeta)")
    }

    /// Si toca preguntar solo: encendido y con un día desde la última respuesta (o nunca).
    static func toca(encendido: Bool, ultima: Date?, ahora: Date) -> Bool {
        guard encendido else { return false }
        guard let ultima else { return true }
        return ahora.timeIntervalSince(ultima) >= intervalo || ahora < ultima
    }
}

/// Una versión publicada: su número ("1.4"), su página, de dónde se baja la app y lo que dice de ella.
struct VersionPublicada: Equatable {
    var numero: String
    var pagina: URL
    var descarga: URL
    var notas: String
}
