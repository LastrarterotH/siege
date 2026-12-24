import Foundation

// El reto del día: uno por día, igual contra cualquier rival, que se cumple en cualquier partida de ese día.
// Cumplirlo días seguidos arma una racha. Es lo que invita a volver mañana.

/// El día del calendario, contado desde el 1 de enero de 2026 en la hora del Mac. Con un número entero
/// es fácil saber si dos días van seguidos.
enum Dia {
    static func numero(de fecha: Date, calendario: Calendar = .current) -> Int {
        guard let inicio = calendario.date(from: DateComponents(year: 2026, month: 1, day: 1)) else { return 0 }
        return calendario.dateComponents([.day], from: calendario.startOfDay(for: inicio),
                                         to: calendario.startOfDay(for: fecha)).day ?? 0
    }
}

enum RetoDelDia {
    /// Lo que da cumplirlo, una vez por día.
    static let puntos = 50

    private static func reto(_ clave: String, _ texto: String, _ regla: Regla, pista: String) -> Reto {
        Reto(id: "dia-\(clave)", nivel: 0, texto: texto, pista: pista, regla: regla)
    }

    /// Los retos que pueden tocar. Todos se pueden cumplir contra cualquier rival y en una sola partida.
    static let lista: [Reto] = [
        reto("caballo", "Captura con un caballo", .capturarCon(.caballo), pista: "El caballo salta en L. Busco qué tiene a tiro."),
        reto("jaque-torre", "Da jaque con una torre", .jaqueCon(.torre), pista: "La torre da jaque en línea recta, de lejos."),
        reto("sola", "Captura una pieza sin defensa", .capturarSinDefensa, pista: "Miro qué pieza del rival nadie cuida."),
        reto("enroque", "Enroca en tus primeras 10 jugadas", .sacar(caballos: 0, alfiles: 0, enroque: true, en: 10),
             pista: "Primero el rey a salvo, detrás de sus peones."),
        reto("alfil", "Captura con un alfil", .capturarCon(.alfil), pista: "El alfil captura en diagonal, de lejos."),
        reto("caza-caballo", "Captura un caballo", .capturar(.caballo), pista: "Los caballos del rival saltan cerca: los vigilo."),
        reto("jaque-peon", "Da jaque con un peón", .jaqueCon(.peon), pista: "El peón da jaque en diagonal, igual que captura."),
        reto("regalar", "Termina sin regalar piezas", .sinRegalar, pista: "Antes de mover, miro quién cuida mi pieza."),
        reto("torre", "Captura con una torre", .capturarCon(.torre), pista: "La torre captura derecho, tan lejos como quiera."),
        reto("jaque-caballo", "Da jaque con un caballo", .jaqueCon(.caballo), pista: "Del jaque de un caballo nadie se tapa."),
        reto("afuera", "Saca 4 piezas en 10 jugadas", .sacar(caballos: 2, alfiles: 2, enroque: false, en: 10),
             pista: "Caballos y alfiles afuera: así juegan todas."),
        reto("caza-torre", "Captura una torre", .capturar(.torre), pista: "Una torre vale mucho. Busco una sin defensa."),
        reto("rey", "Captura con tu rey", .capturarCon(.rey), pista: "El rey también captura, si la pieza está sola."),
        reto("jaque-alfil", "Da jaque con un alfil", .jaqueCon(.alfil), pista: "El alfil da jaque en diagonal, desde lejos."),
        reto("columna", "Lleva una torre a una columna abierta", .torreEnColumnaAbierta,
             pista: "Sin peones en la columna, la torre corre libre."),
        reto("peon", "Captura con un peón", .capturarCon(.peon), pista: "El peón avanza derecho, pero captura en diagonal."),
        reto("dama", "Termina sin perder tu dama", .cuidarDama(ganando: false), pista: "La dama es mi pieza más fuerte: la cuido."),
        reto("caza-alfil", "Captura un alfil", .capturar(.alfil), pista: "Busco un alfil del rival que nadie cuide."),
        reto("jaque-dama", "Da jaque con tu dama", .jaqueCon(.dama), pista: "La dama da jaque en recta y en diagonal."),
        reto("coronar", "Corona un peón", .coronar, pista: "Un peón que llega al final se vuelve dama."),
    ]

    /// El reto de ese día. Los días seguidos saltan de a siete por la lista: dos retos parecidos no caen juntos,
    /// y en veinte días pasan todos.
    static func de(dia: Int) -> Reto {
        let n = lista.count
        return lista[((dia * 7) % n + n) % n]
    }

    static func reto(_ id: String) -> Reto? { lista.first { $0.id == id } }
}
