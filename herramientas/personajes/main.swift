import CoreGraphics
import Foundation
import ImageIO

// Dibuja las hojas de personajes en PNG, para revisar cómo se ven.
//   personajes <carpeta>
//   personajes <carpeta> <nivel> [fondo en hexadecimal]   además, ese rival en cada gesto, en grande y en chico

func guardar(_ imagen: CGImage?, _ ruta: String) {
    guard let imagen,
          let salida = CGImageDestinationCreateWithURL(URL(fileURLWithPath: ruta) as CFURL, "public.png" as CFString, 1, nil) else {
        FileHandle.standardError.write(Data("No pude dibujar \(ruta).\n".utf8))
        exit(1)
    }
    CGImageDestinationAddImage(salida, imagen, nil)
    guard CGImageDestinationFinalize(salida) else { exit(1) }
    print(ruta)
}

let argumentos = Array(CommandLine.arguments.dropFirst())
guard let carpeta = argumentos.first else {
    FileHandle.standardError.write(Data("uso: personajes <carpeta>\n".utf8))
    exit(64)
}
try? FileManager.default.createDirectory(atPath: carpeta, withIntermediateDirectories: true)
guardar(DibujoPersonajes.hoja(), carpeta + "/personajes.png")
guardar(DibujoPersonajes.hojaGrande(), carpeta + "/rivales.png")

if argumentos.count > 1, let nivel = Int(argumentos[1]) {
    let rival = Elenco.nivel(nivel)
    let fondo = argumentos.count > 2 ? UInt32(argumentos[2], radix: 16) ?? rival.fondo : rival.fondo
    let gestos = Gesto.allCases
    // Arriba, cada gesto en grande; abajo, los mismos al tamaño de los retratos de la app, sin agrandar.
    let lado: CGFloat = 260, hueco: CGFloat = 16, chicos: [CGFloat] = [96, 64, 44, 32]
    let ancho = hueco + (lado + hueco) * 5
    let alto = hueco + (lado + hueco) * 2 + chicos.reduce(0) { $0 + $1 + hueco }
    if let ctx = DibujoMarca.contexto(ancho: Int(ancho), alto: Int(alto)) {
        ctx.setFillColor(DibujoMarca.blanco)
        ctx.fill(CGRect(x: 0, y: 0, width: ancho, height: alto))
        for (n, gesto) in gestos.enumerated() {
            let caja = CGRect(x: hueco + CGFloat(n % 5) * (lado + hueco), y: hueco + CGFloat(n / 5) * (lado + hueco), width: lado, height: lado)
            DibujoPersonajes.retrato(rival.personaje, gesto: gesto, fondo: fondo, en: ctx, caja: caja)
        }
        // El último lugar de arriba: con los ojos cerrados, como cuando parpadea.
        DibujoPersonajes.retrato(rival.personaje, gesto: rival.gesto, parpadeo: true, fondo: fondo, en: ctx,
                                 caja: CGRect(x: hueco + 4 * (lado + hueco), y: hueco + lado + hueco, width: lado, height: lado))
        var y = hueco + (lado + hueco) * 2
        for chico in chicos {
            for (n, gesto) in gestos.enumerated() {
                DibujoPersonajes.retrato(rival.personaje, gesto: gesto, fondo: fondo, en: ctx,
                                         caja: CGRect(x: hueco + CGFloat(n) * (chico + hueco), y: y, width: chico, height: chico))
            }
            y += chico + hueco
        }
        // A la derecha de los chicos: sus premios, puestos en el personaje de partida.
        for (n, premio) in Tienda.premios(deNivel: nivel).enumerated() {
            let vestido = Tienda.probar(premio, sobre: DibujoPersonajes.jugador, con: Perfil(nombre: ""))
            let medida: CGFloat = 170
            DibujoPersonajes.retrato(vestido, gesto: .contento, fondo: DibujoPersonajes.fondoJugador, en: ctx,
                                     caja: CGRect(x: ancho - (medida + hueco) * CGFloat(n + 1), y: alto - medida - hueco, width: medida, height: medida))
        }
        guardar(ctx.makeImage(), carpeta + "/rival-\(nivel).png")
    }
}
