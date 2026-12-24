import Foundation

// Los ocho rivales que defienden el castillo: quiénes son, cómo juegan y qué dicen.

/// El momento de la partida visto por un rival. De aquí sale lo que dice.
enum Momento: String, CaseIterable {
    /// La partida recién empieza.
    case saludo
    /// Está buscando su jugada.
    case piensa
    /// Acaba de capturar una pieza.
    case capturo
    /// Le acaban de capturar una pieza.
    case perdioPieza
    /// Tiene en jaque a quien juega.
    case daJaque
    /// Le dieron jaque.
    case enJaque
    case vaGanando, vaPerdiendo
    /// Le toca a la persona y no pasa nada especial.
    case espera
    case gano, perdio, tablas
}

/// Un rival: un personaje con nombre, que juega con la fuerza de un nivel.
struct Contrincante: Identifiable {
    let nivel: Int
    let nombre: String
    /// Cómo se le dice donde el nombre entero no cabe: en un botón o en el encabezado de una columna.
    var corto: String?
    /// Quién es en el castillo: "el paje", "la reina".
    let quien: String
    let personaje: Personaje
    /// El color del círculo de su retrato.
    let fondo: UInt32
    /// La cara que pone cuando no pasa nada: cada uno tiene su carácter.
    let gesto: Gesto
    /// Cómo juega, en una línea, para quien lo va a enfrentar.
    let comoJuega: String
    let frases: [Momento: [String]]

    var id: Int { nivel }
    /// El nombre para los lugares angostos: el corto si tiene, y si no el de siempre.
    var nombreCorto: String { corto ?? nombre }

    /// Lo que dice en ese momento. `variante` elige entre sus frases; con la misma variante dice lo mismo.
    func frase(_ momento: Momento, variante: Int = 0) -> String {
        guard let lista = frases[momento], !lista.isEmpty else { return "" }
        return lista[abs(variante) % lista.count]
    }
}

enum Elenco {
    /// El rival de ese nivel; fuera de rango, el más cercano.
    static func nivel(_ n: Int) -> Contrincante { todos[max(1, min(todos.count, n)) - 1] }

    /// Del más fácil al más difícil. El orden es el de los niveles: el rival 3 juega con el nivel 3.
    static let todos: [Contrincante] = [
        Contrincante(
            nivel: 1, nombre: "Pipo", quien: "el paje",
            personaje: Personaje(rostro: .nino, piel: 0xFFDCC2, ojos: 0x3E8E5A, peinado: .flequillo, pelo: 0xD9622B, ropa: .paje,
                                 colorRopa: 0x2FAE68, sombrero: .olla, rasgos: [.pecas]),
            fondo: 0xCDEFD9, gesto: .preocupado,
            comoJuega: "Recién aprende. Regala piezas sin darse cuenta.",
            frases: [
                .saludo: ["Ho-hola. Yo recién estoy aprendiendo.", "¿Jugamos? Prometo no hacer trampa."],
                .piensa: ["A ver… ¿cómo se movía el caballo?", "Mmm… creo que esta."],
                .capturo: ["¡Capturé una pieza! ¿Viste?", "¡Ups! ¿Era tuya? Perdón."],
                .perdioPieza: ["¡Uy! No la vi venir.", "Ay, esa pieza me gustaba."],
                .daJaque: ["¿Eso es jaque? ¡Es jaque!"],
                .enJaque: ["¡Mi rey! ¿Qué hago, qué hago?"],
                .vaGanando: ["¿Voy ganando? No lo puedo creer."],
                .vaPerdiendo: ["Me quedan poquitas piezas…"],
                .espera: ["Tómate tu tiempo. Yo espero.", "¿Qué vas a mover?"],
                .gano: ["¿Gané yo? ¡Gané yo!"],
                .perdio: ["Juegas muy bien. ¿Me enseñas?"],
                .tablas: ["¿Empate? ¡Para mí es un triunfo!"],
            ]),
        Contrincante(
            nivel: 2, nombre: "Trasto", quien: "el bufón",
            personaje: Personaje(rostro: .ovalado, piel: 0xF3BE95, peinado: .rizado, pelo: 0x6A4428, nariz: .redonda, ropa: .bufon,
                                 colorRopa: 0x8656E8, sombrero: .bufon, colorSombrero: 0x8656E8, rasgos: [.rombo]),
            fondo: 0xFFEDB3, gesto: .contento,
            comoJuega: "Juega por jugar. Se distrae seguido.",
            frases: [
                .saludo: ["¡Tachán! Vine a jugar y a reírme.", "Adivina qué pieza voy a mover. ¡Yo tampoco sé!"],
                .piensa: ["Tin, marín, de do pingüé…", "Esta pieza tiene cara de querer pasear."],
                .capturo: ["¡Tu pieza desapareció! Magia.", "¡Me la llevo de recuerdo!"],
                .perdioPieza: ["¡Oye! Esa era mi favorita.", "Bah, me quedan más."],
                .daJaque: ["¡Jaque! Y esta vez no es broma."],
                .enJaque: ["¡Ay! A mi rey no le hizo gracia."],
                .vaGanando: ["¿Quién se ríe ahora? ¡Yo!"],
                .vaPerdiendo: ["Ya no me estoy riendo tanto."],
                .espera: ["Mueve, mueve, que me aburro.", "¿Te cuento un chiste mientras piensas?"],
                .gano: ["¡Gané! Ni yo me lo esperaba."],
                .perdio: ["Me ganaste. ¡Qué buen chiste!"],
                .tablas: ["Empate. Nos reímos los dos."],
            ]),
        Contrincante(
            nivel: 3, nombre: "Brida", quien: "la jinete",
            personaje: Personaje(rostro: .ovalado, piel: 0xD49A6A, peinado: .trenza, pelo: 0x23222A, ropa: .armadura, colorRopa: 0x3F7BF6,
                                 sombrero: .casco, colorSombrero: 0x3F7BF6, pestanas: true, aros: true),
            fondo: 0xCFE1FF, gesto: .tranquilo,
            comoJuega: "Ya sabe mover. Todavía se le escapan piezas.",
            frases: [
                .saludo: ["Mis caballos ya están ensillados.", "Prepara tus piezas. Las mías saltan."],
                .piensa: ["¿Por dónde salto ahora?", "Un caballo nunca va derecho."],
                .capturo: ["¡Al galope! Esa pieza es mía.", "No la cuidaste, y pasé por ahí."],
                .perdioPieza: ["Buen golpe. No se repite.", "Me descuidé. Te felicito."],
                .daJaque: ["¡Jaque! Tu rey quedó en mi camino."],
                .enJaque: ["¡So! Tengo que frenar esto."],
                .vaGanando: ["Mi tropa va adelante."],
                .vaPerdiendo: ["Todavía me quedan fuerzas."],
                .espera: ["Tu turno. Piensa bien el salto.", "Cuida tus piezas, que voy por ellas."],
                .gano: ["Victoria. Diste buena pelea."],
                .perdio: ["Me ganaste limpio. Pasa, te lo ganaste."],
                .tablas: ["Empate. Ninguno retrocedió."],
            ]),
        Contrincante(
            nivel: 4, nombre: "Fray Sesgo", quien: "el alfil",
            personaje: Personaje(rostro: .alargado, piel: 0xFFDCC2, ojos: 0x5F7FA8, peinado: .mechones, pelo: 0xB4B7C2, nariz: .recta,
                                 ropa: .habito, colorRopa: 0x8656E8, sombrero: .mitra, colorSombrero: 0xF6F6F9, lentes: .redondos,
                                 rasgos: [.arrugas]),
            fondo: 0xE8DDFB, gesto: .tranquilo,
            comoJuega: "Mira una jugada más allá. A veces se descuida.",
            frases: [
                .saludo: ["Bienvenido. Aquí se juega con calma.", "Paciencia: yo siempre voy en diagonal."],
                .piensa: ["Déjame meditarlo un momento.", "Cada jugada tiene su razón."],
                .capturo: ["Esa pieza estaba sola. Lo siento.", "Una pieza sin defensa se pierde."],
                .perdioPieza: ["Bien visto. Aprendo de ti.", "Me apuré. Mala costumbre."],
                .daJaque: ["Jaque. Con todo respeto."],
                .enJaque: ["Vaya. Mi rey necesita refugio."],
                .vaGanando: ["La paciencia da frutos."],
                .vaPerdiendo: ["Estás jugando muy bien."],
                .espera: ["Mira todo el tablero antes de mover.", "Sin apuro. Las diagonales esperan."],
                .gano: ["Buena partida. Vuelve cuando quieras."],
                .perdio: ["Me ganaste. Tienes mi bendición."],
                .tablas: ["Tablas. Un final justo."],
            ]),
        Contrincante(
            nivel: 5, nombre: "Doña Almena", quien: "la torre",
            personaje: Personaje(rostro: .cuadrado, piel: 0x9A6240, ojos: 0x3A2A1C, peinado: .largo, pelo: 0x23222A, nariz: .recta,
                                 ropa: .armadura, colorRopa: 0x7C7F8C, sombrero: .almena, cejasBravas: true, rasgos: [.cicatriz]),
            fondo: 0xDCDFE8, gesto: .tranquilo,
            comoJuega: "Juega seguido. Casi no regala piezas.",
            frases: [
                .saludo: ["Por mi muralla no pasa nadie.", "Vienes a derribarme. Inténtalo."],
                .piensa: ["Reviso mis defensas.", "Un ladrillo a la vez."],
                .capturo: ["Lo que toca mi muralla, se queda.", "Una pieza menos en tu ejército."],
                .perdioPieza: ["Una grieta. La voy a tapar.", "Eso no estaba en mis planes."],
                .daJaque: ["Jaque. Mis torres ya te vieron."],
                .enJaque: ["¿Jaque a mí? Qué atrevimiento."],
                .vaGanando: ["Mi muralla sigue en pie."],
                .vaPerdiendo: ["Aguanto. Siempre aguanto."],
                .espera: ["Mueve. Yo no me canso de esperar.", "Cada descuido tuyo lo cobro."],
                .gano: ["La muralla resistió. Vuelve a intentarlo."],
                .perdio: ["Derribaste mi muralla. Mis respetos."],
                .tablas: ["Tablas. Nadie pasó, nadie cayó."],
            ]),
        Contrincante(
            nivel: 6, nombre: "Dama Brava", quien: "la reina",
            personaje: Personaje(rostro: .ovalado, piel: 0xF3BE95, ojos: 0x3E8E5A, peinado: .mono, pelo: 0xF0C25A, ropa: .vestido,
                                 colorRopa: 0xFF5C93, sombrero: .tiara, pestanas: true, aros: true, rasgos: [.lunar]),
            fondo: 0xFFD6E4, gesto: .confiado,
            comoJuega: "Aficionada. Aprovecha tus descuidos.",
            frases: [
                .saludo: ["Qué ternura. ¿Vienes a jugar conmigo?", "Que sea rápido. Tengo un reino que mandar."],
                .piensa: ["Silencio. Estoy eligiendo.", "¿Cuál de mis ataques te gusta menos?"],
                .capturo: ["Gracias por el regalo.", "Eso te pasa por descuidarte."],
                .perdioPieza: ["¡Cómo te atreves!", "Disfrútalo. No habrá otra."],
                .daJaque: ["Jaque, querido rey. Inclínate."],
                .enJaque: ["¿Jaque a la reina? Esto no se queda así."],
                .vaGanando: ["Como debe ser: yo arriba."],
                .vaPerdiendo: ["No celebres todavía."],
                .espera: ["Te espero. No toda la tarde.", "Piensa, piensa. No te va a alcanzar."],
                .gano: ["Era de esperar. Ensaya más."],
                .perdio: ["Me ganaste. No se lo cuentes a nadie."],
                .tablas: ["¿Empate? Hoy estuve generosa."],
            ]),
        Contrincante(
            nivel: 7, nombre: "Rey Roque", quien: "el rey",
            personaje: Personaje(rostro: .cuadrado, piel: 0xFFDCC2, ojos: 0x3F6FB5, peinado: .corto, pelo: 0xF1F1F5, nariz: .redonda,
                                 ropa: .manto, colorRopa: 0x2B58C9, sombrero: .coronaReal, vello: .barba),
            fondo: 0xCFDBF7, gesto: .enojado,
            comoJuega: "Aficionado firme. Cuesta sacarle ventaja.",
            frases: [
                .saludo: ["¿Quién se atreve a molestar al rey?", "Venciste a mi reina. Conmigo no podrás."],
                .piensa: ["No me apures. Los reyes piensan lento.", "Hmm. Hmm. Hmm."],
                .capturo: ["¡Ja! Esa pieza ahora es del reino.", "Así aprenden a respetar la corona."],
                .perdioPieza: ["¡Guardias! Ah, cierto: era mi guardia.", "¡Esto es un atropello!"],
                .daJaque: ["¡Jaque! Arrodíllate ante el rey."],
                .enJaque: ["¡Jaque al rey! ¡Qué falta de respeto!"],
                .vaGanando: ["El reino está tranquilo."],
                .vaPerdiendo: ["Grrr. Esto no me gusta nada."],
                .espera: ["Mueve de una vez.", "Te estoy mirando."],
                .gano: ["El rey sigue en su trono."],
                .perdio: ["Perdí… Mi corona es tuya."],
                .tablas: ["Tablas. Te salvaste por poco."],
            ]),
        // El jefe final es Paltita: un panda de peluche con capucha de palta y chaleco azul, aquí de gran maestro.
        // Habla como alguien que ha pasado muchos videojuegos.
        Contrincante(
            nivel: 8, nombre: "Maestro Paltosky", corto: "Paltosky", quien: "el gran maestro",
            personaje: Personaje(rostro: .panda, piel: 0xF4F0E6, ojos: 0x3FA9E0, peinado: .calvo, ropa: .chaleco, colorRopa: 0x2747D6,
                                 sombrero: .palta, lentes: .monoculo),
            fondo: 0xFFD86B, gesto: .tranquilo,
            comoJuega: "El jefe final del castillo. Hay que jugar atento.",
            frases: [
                .saludo: ["Soy Paltosky, el jefe final. ¿Guardaste la partida?", "Vencí a un dragón de lava. A ver qué traes tú.",
                          "Último nivel. Aquí no hay hongos de vida extra."],
                .piensa: ["Cargando jugada maestra... 99 %.", "Espera. Estoy mirando el mapa completo.",
                          "En Tetris esto sería una línea perfecta."],
                .capturo: ["¡Es súper efectivo!", "Esa pieza se fue por la tubería.", "Combo. Y todavía tengo la barra llena."],
                .perdioPieza: ["Ni siquiera Doom Slayer se atrevió a tanto.", "¡Auch! Eso dolió como un caparazón azul.",
                               "Perdí una vida. Me quedan varias."],
                .daJaque: ["Jaque. A tu rey le queda un solo corazón.", "Jaque. Tu rey parpadea en rojo."],
                .enJaque: ["Se parece a una jugada que me hicieron en Lumiere.", "¿Jaque? Tranquilo, Paltosky: usa una poción."],
                .vaGanando: ["Voy primero, como en Mario Kart sin caparazones.", "A este ritmo me llevo las tres estrellas."],
                .vaPerdiendo: ["Se puso en modo difícil. Me gusta.", "Calma. Los jefes tenemos segunda fase."],
                .espera: ["Tu turno. Piensa con calma: aquí no hay reloj.", "Es peligroso ir solo. Lleva un caballo.",
                          "Te espero. Mientras, me como un bambú."],
                .gano: ["Fin del juego. ¿Continuar? Te espero.", "Jugaste bien. Vuelve por la revancha."],
                .perdio: ["¡Me venciste! Logro desbloqueado: gran maestro.", "GG. Pasaste el juego. Que corran los créditos."],
                .tablas: ["Empate. Guardemos la partida y seguimos después."],
            ]),
    ]
}
