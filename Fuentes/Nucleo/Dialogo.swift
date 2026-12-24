import Foundation

// Lo que se ve y se lee de los dos personajes en cada momento: sus caras, lo que dicen y qué piezas peligran.
// Las caras salen de `animos`; aquí se les pone texto con las mismas reglas, para que cara y frase digan lo mismo.

extension Tipo {
    /// Con artículo: "el caballo", "la torre".
    var conEl: String { self == .torre || self == .dama ? "la \(nombre)" : "el \(nombre)" }
    /// "un caballo", "una torre".
    var conUn: String { self == .torre || self == .dama ? "una \(nombre)" : "un \(nombre)" }
}

/// Los dos personajes en un momento de la partida.
struct Escena: Equatable {
    var jugador: Gesto
    var rival: Gesto
    /// Lo que dice cada uno. Vacío si no dice nada.
    var dichoJugador: String
    var dichoRival: String
    /// Las piezas de la persona que el rival puede capturar ganando material. Solo en su turno.
    var peligro: [Casilla]
}

extension Mesa {
    /// La pieza que se capturó en la última jugada y quién la capturó.
    var ultimaCaptura: (quien: Bando, tipo: Tipo)? {
        guard let j = partida.ultima, partida.posiciones.count >= 2 else { return nil }
        let antes = partida.posiciones[partida.posiciones.count - 2]
        if let capturada = antes[j.hasta] { return (antes.turno, capturada.tipo) }
        // Al paso: el peón sale en diagonal a una casilla vacía.
        if antes[j.desde]?.tipo == .peon && j.desde.columna != j.hasta.columna { return (antes.turno, .peon) }
        return nil
    }

    /// Las piezas de la persona en peligro, cuando le toca jugar y todavía puede hacer algo.
    var enPeligro: [Casilla] {
        turnoHumano ? partida.actual.colgadas(de: humano) : []
    }

    /// Las caras y las frases de ahora. `pensando` dice si el rival está buscando su jugada.
    func escena(pensando: Bool, rival contrincante: Contrincante) -> Escena {
        let caras = animos(pensando: pensando)
        return Escena(jugador: caras.jugador,
                      // Cuando no pasa nada, cada rival pone la cara de su carácter.
                      rival: caras.rival == .tranquilo ? contrincante.gesto : caras.rival,
                      dichoJugador: dichoDelJugador(),
                      dichoRival: contrincante.frase(momento(pensando: pensando), variante: partida.jugadas.count / 2),
                      peligro: enPeligro)
    }

    /// Lo que dice el personaje de quien juega. Sigue el orden de `animos`: la primera regla que calza manda.
    func dichoDelJugador() -> String {
        let h = humano
        let pos = partida.actual
        if let fin = partida.final {
            if case .tiempo(let ganador) = fin {
                return ganador == h ? "¡Se le acabó el tiempo! ¡Gané!" : "Se me acabó el tiempo. La próxima miro más el reloj."
            }
            if case .mate(let ganador) = fin {
                return ganador == h ? "¡Jaque mate! ¡Gané!" : "Me ganó. La próxima va a ser distinta."
            }
            return "Empate. Estuvo reñida."
        }
        if coronacion != nil { return "¡Mi peón llegó al final! ¿En qué lo convierto?" }
        if pos.enJaque { return turnoHumano ? "¡Estoy en jaque! Tengo que salvar a mi rey." : "¡Jaque!" }
        let peligro = enPeligro
        if let primera = peligro.first, let pieza = pos[primera] {
            if peligro.count == 1 { return "¡Ojo! Me pueden capturar \(pieza.tipo.conEl) de \(primera.nombre)." }
            return "¡Ojo! Tengo \(peligro.count) piezas en peligro."
        }
        if turnoHumano, let s = seleccion, let pieza = pos[s] {
            let femenina = pieza.tipo == .torre || pieza.tipo == .dama
            return femenina ? "¿A dónde la llevo?" : "¿A dónde lo llevo?"
        }
        if let captura = ultimaCaptura {
            if captura.quien == h { return captura.tipo == .dama ? "¡Capturé la dama!" : "¡Capturé \(captura.tipo.conUn)!" }
            if captura.tipo.valor >= 3 { return "Perdí mi \(captura.tipo.nombre)…" }
        }
        if partida.jugadas.isEmpty && turnoHumano { return "Empiezo yo. ¿Qué muevo?" }
        if turnoHumano && pos.material(de: h) - pos.material(de: h.rival) >= 3 { return "Voy ganando. Con calma." }
        return ""
    }

    /// El momento que vive el rival. Sigue el orden de `animos`, igual que la cara que pone.
    func momento(pensando: Bool) -> Momento {
        let h = humano, r = humano.rival
        let pos = partida.actual
        if let fin = partida.final {
            if let ganador = fin.ganador { return ganador == r ? .gano : .perdio }
            return .tablas
        }
        if coronacion != nil { return .vaPerdiendo }
        if pos.enJaque { return turnoHumano ? .daJaque : .enJaque }
        let captura = ultimaCaptura
        if captura?.quien == h { return .perdioPieza }
        if partida.jugadas.count < 2 { return .saludo }
        if pensando { return .piensa }
        if captura?.quien == r { return .capturo }
        let ventaja = pos.material(de: h) - pos.material(de: r)
        if ventaja <= -3 { return .vaGanando }
        if ventaja >= 5 { return .vaPerdiendo }
        return .espera
    }
}
