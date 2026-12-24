import Foundation

// La cara de los dos personajes según cómo va la partida. Cada gesto sale de la primera regla que calce.

/// Cómo se siente quien juega y cómo se siente su rival.
struct Animos: Equatable {
    var jugador: Gesto
    var rival: Gesto
}

extension Mesa {
    /// Los gestos de ahora. `pensando` dice si el rival (el motor) está buscando su jugada.
    func animos(pensando: Bool) -> Animos {
        let h = humano, r = humano.rival
        let pos = partida.actual
        let turnoH = pos.turno == h
        let colgadasH = turnoH && !pos.colgadas(de: h).isEmpty

        // La captura de la última jugada: quién la hizo y cuánto valía la pieza.
        var capturo: Bando?
        var valor = 0
        if partida.posiciones.count >= 2 {
            let antes = partida.posiciones[partida.posiciones.count - 2]
            let movio = antes.turno
            // Se compara el material del que NO movió: una coronación sube el del que movió, no el suyo.
            let perdido = antes.material(de: movio.rival) - pos.material(de: movio.rival)
            if perdido > 0 { capturo = movio; valor = perdido }
        }
        let ventaja = pos.material(de: h) - pos.material(de: r)

        return Animos(
            jugador: gestoDelJugador(h: h, r: r, pos: pos, turnoH: turnoH, colgadasH: colgadasH,
                                     capturo: capturo, valor: valor, ventaja: ventaja),
            rival: gestoDelRival(h: h, r: r, pos: pos, turnoH: turnoH, colgadasH: colgadasH,
                                 capturo: capturo, valor: valor, ventaja: ventaja, pensando: pensando))
    }

    private func gestoDelJugador(h: Bando, r: Bando, pos: Posicion, turnoH: Bool, colgadasH: Bool,
                                 capturo: Bando?, valor: Int, ventaja: Int) -> Gesto {
        if let fin = partida.final {
            if let ganador = fin.ganador { return ganador == h ? .festejando : .triste }
            return .tranquilo
        }
        if coronacion != nil { return .contento }
        if pos.enJaque { return turnoH ? .asustado : .confiado }
        if colgadasH { return .preocupado }
        if turnoH && seleccion != nil { return .pensando }
        if capturo == h { return .contento }
        if capturo == r && valor >= 3 { return .triste }
        if ventaja >= 3 { return .confiado }
        return .tranquilo
    }

    private func gestoDelRival(h: Bando, r: Bando, pos: Posicion, turnoH: Bool, colgadasH: Bool,
                               capturo: Bando?, valor: Int, ventaja: Int, pensando: Bool) -> Gesto {
        if let fin = partida.final {
            if let ganador = fin.ganador { return ganador == r ? .festejando : .triste }
            return .tranquilo
        }
        if coronacion != nil { return .preocupado }
        if pos.enJaque { return turnoH ? .confiado : .asustado }
        if capturo == h { return valor >= 3 ? .enojado : .preocupado }
        if pensando { return .pensando }
        if capturo == r { return .contento }
        if colgadasH { return .confiado }
        if ventaja <= -3 { return .confiado }
        if ventaja >= 5 { return .preocupado }
        return .tranquilo
    }
}
