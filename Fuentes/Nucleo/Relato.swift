import Foundation

/// Lo que la app le dice a la persona sobre cómo va la partida: una línea grande y una de detalle.
struct Relato: Equatable {
    let titulo: String
    let detalle: String
    /// Si la partida terminó.
    var terminada = false
}

extension Mesa {
    /// Qué decir ahora. `pensando` es si el motor está buscando su jugada; `rival` es cómo se llama quien juega en contra.
    func relato(pensando: Bool, rival: String = Marca.nombre) -> Relato {
        let p = partida.actual
        if let final = partida.final {
            switch final {
            case .mate(let ganador):
                return Relato(titulo: "Jaque mate", detalle: ganador == humano ? "Ganaste." : "Ganó \(rival).", terminada: true)
            case .ahogado:
                return Relato(titulo: "Tablas", detalle: "Rey ahogado: a quien le toca no le queda jugada.", terminada: true)
            case .repeticion:
                return Relato(titulo: "Tablas", detalle: "La misma posición se repitió tres veces.", terminada: true)
            case .cincuenta:
                return Relato(titulo: "Tablas", detalle: "Cincuenta jugadas sin capturas ni avances de peón.", terminada: true)
            case .material:
                return Relato(titulo: "Tablas", detalle: "No queda material para dar mate.", terminada: true)
            case .tiempo(let ganador):
                return Relato(titulo: "Se acabó el tiempo", detalle: ganador == humano ? "Ganaste." : "Ganó \(rival).", terminada: true)
            case .tiempoSinMate(let cayo):
                return Relato(titulo: "Tablas", detalle: cayo == humano ? "Se te acabó el tiempo, pero ya no te podían dar mate."
                                                                         : "Se le acabó el tiempo, pero ya no le podías dar mate.", terminada: true)
            }
        }
        if turnoMotor {
            let detalle = p.enJaque ? "Le diste jaque." : (partida.jugadas.isEmpty ? "Abre \(rival), con blancas." : "")
            return Relato(titulo: pensando ? "\(rival) piensa…" : "Le toca a \(rival)", detalle: detalle)
        }
        if coronacion != nil {
            return Relato(titulo: "Elige la pieza", detalle: "Tu peón llegó al final.")
        }
        if p.enJaque {
            return Relato(titulo: "Te toca", detalle: "Estás en jaque.")
        }
        if let ultima = partida.anotadas.last, !partida.jugadas.isEmpty {
            return Relato(titulo: "Te toca", detalle: "\(rival) jugó \(ultima).")
        }
        return Relato(titulo: "Te toca", detalle: humano == .blancas ? "Juegas con blancas: mueve una pieza." : "Juegas con negras: mueve una pieza.")
    }
}

extension Nivel {
    /// La línea que acompaña al nivel elegido.
    var descripcion: String {
        switch modo {
        case .sorteo: return "Nivel \(numero): \(nombre)"
        case .elo(let elo, _): return "Nivel \(numero): \(nombre) (Elo \(elo))"
        case .pleno: return "Nivel \(numero): \(nombre)"
        }
    }
}
