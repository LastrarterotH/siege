import Foundation

/// Las versiones publicadas: comparar números y leer lo que contesta GitHub sin bajar nada de otro lado.
func pruebasVersiones() {
    print("\nVersiones nuevas")

    func respuesta(etiqueta: String = "v1.4", pagina: String = "https://github.com/LastrarterotH/siege/releases/tag/v1.4",
                   archivo: String = "Siege.zip",
                   descarga: String = "https://github.com/LastrarterotH/siege/releases/download/v1.4/Siege.zip",
                   borrador: Bool = false, preliminar: Bool = false) -> Data {
        let o: [String: Any] = ["tag_name": etiqueta, "html_url": pagina, "draft": borrador, "prerelease": preliminar,
                                "body": "Novedades", "assets": [["name": archivo, "browser_download_url": descarga]]]
        return try! JSONSerialization.data(withJSONObject: o)
    }

    prueba("los números de versión se comparan como números, no como texto") {
        try esperar(Versiones.esMasNueva("1.4", que: "1.3"))
        try esperar(Versiones.esMasNueva("1.10", que: "1.9"))
        try esperar(Versiones.esMasNueva("v2.0", que: "1.9.9"))
        try esperar(!Versiones.esMasNueva("1.3", que: "1.3.0"))
        try esperar(!Versiones.esMasNueva("1.3", que: "1.4"))
        try esperar(!Versiones.esMasNueva("nueva", que: "1.3"))
        try igual(Versiones.partes("v1.6.2"), [1, 6, 2])
        try igual(Versiones.partes("1.x"), nil)
        try esperar(Versiones.partes(Marca.version) != nil, Marca.version)
    }

    prueba("de GitHub se lee el número, la página y la descarga, solo si son de este repositorio") {
        let v = Versiones.leer(respuesta())
        try igual(v?.numero, "1.4")
        try igual(v?.descarga.absoluteString, "https://github.com/LastrarterotH/siege/releases/download/v1.4/Siege.zip")
        try igual(v?.notas, "Novedades")
        try igual(Versiones.leer(respuesta(descarga: "https://ejemplo.com/Siege.zip")), nil)
        try igual(Versiones.leer(respuesta(descarga: "https://github.com/otro/siege/releases/download/v1.4/Siege.zip")), nil)
        try igual(Versiones.leer(respuesta(descarga: "http://github.com/LastrarterotH/siege/releases/download/v1.4/Siege.zip")), nil)
        try igual(Versiones.leer(respuesta(pagina: "https://github.com/otro/siege/releases/tag/v1.4")), nil)
        try igual(Versiones.leer(respuesta(archivo: "Otra.zip")), nil)
        try igual(Versiones.leer(respuesta(borrador: true)), nil)
        try igual(Versiones.leer(respuesta(preliminar: true)), nil)
        try igual(Versiones.leer(respuesta(etiqueta: "la nueva")), nil)
        try igual(Versiones.leer(Data("no es json".utf8)), nil)
    }

    prueba("solo se pregunta una vez al día, y nunca si está apagado") {
        let ahora = Date()
        try esperar(Versiones.toca(encendido: true, ultima: nil, ahora: ahora))
        try esperar(!Versiones.toca(encendido: false, ultima: nil, ahora: ahora))
        try esperar(!Versiones.toca(encendido: true, ultima: ahora.addingTimeInterval(-3600), ahora: ahora))
        try esperar(Versiones.toca(encendido: true, ultima: ahora.addingTimeInterval(-25 * 3600), ahora: ahora))
        // Si el reloj del Mac volvió atrás, pregunta igual.
        try esperar(Versiones.toca(encendido: true, ultima: ahora.addingTimeInterval(3600), ahora: ahora))
    }
}
