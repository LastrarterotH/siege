import SwiftUI

/// El resumen de una partida terminada, sobre el tablero: cómo salió, las estrellas de los retos, cuántos puntos suma,
/// qué regaló el rival y qué se puede hacer ahora.
struct VistaCierre: View {
    let modelo: ModeloApp
    let cierre: Cierre
    var fija = false
    /// Cuántas estrellas nuevas ya se encendieron: van de a una.
    @State private var encendidas: Int
    /// El resumen ya celebró antes y vuelve a aparecer (al cerrar el repaso, al volver del personaje): va quieto,
    /// con sus estrellas ya encendidas y sin papel picado.
    @State private var repetido: Bool

    init(modelo: ModeloApp, cierre: Cierre, fija: Bool = false) {
        self.modelo = modelo
        self.cierre = cierre
        self.fija = fija
        // Lo que vale es el momento en que la tarjeta aparece: la celebración va una sola vez por partida.
        _repetido = State(initialValue: modelo.cierreFestejado)
        _encendidas = State(initialValue: modelo.cierreFestejado ? cierre.estrellasNuevas : 0)
    }

    var body: some View {
        ZStack {
            // Un velo sobre el tablero: la partida ya terminó y los clics no pasan.
            Color.white.opacity(0.74)
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            // Al ganar cae papel picado unos segundos, por detrás de la tarjeta.
            if cierre.resultado == .victoria && !repetido {
                PapelPicado(propio: Diseno.color(modelo.jugador.colorRopa), fija: fija)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            // Con todos los logros, dos premios y la ventana en su tamaño mínimo, la tarjeta holgada no cabe
            // sobre el tablero: entonces va la apretada, con el retrato más chico y menos aire.
            ViewThatFits(in: .vertical) {
                tarjeta(compacta: false).padding(.vertical, 8)
                tarjeta(compacta: true).padding(.vertical, 8)
            }
        }
        .onDisappear { modelo.cierreFestejado = true }
        .task(id: fija) {
            // Las estrellas nuevas se encienden de a una, después de que aparece la tarjeta.
            guard !fija, !repetido else { return }
            try? await Task.sleep(for: .seconds(0.9))
            for n in 0..<cierre.estrellasNuevas {
                encendidas = n + 1
                try? await Task.sleep(for: .seconds(0.35))
            }
        }
    }

    /// Las tres estrellas del rival, grandes: las que ya se tenían, las que se ganaron ahora y las que faltan.
    private func estrellas(compacta: Bool) -> some View {
        let lado: CGFloat = compacta ? 26 : 32
        var vistas = 0
        let filas: [(id: String, encendida: Bool, nueva: Bool)] = cierre.retos.map { r in
            // Una estrella nueva espera su turno para encenderse.
            if r.nueva { vistas += 1 }
            let lista = !r.nueva || fija || vistas <= encendidas
            return (r.id, r.encendida && lista, r.nueva)
        }
        return HStack(spacing: compacta ? 8 : 10) {
            ForEach(filas, id: \.id) { f in
                Estrella(tamano: lado, hueca: !f.encendida, filo: 2)
                    .phaseAnimator([false, true], trigger: f.encendida && f.nueva) { vista, arriba in
                        vista.scaleEffect(arriba ? 1.45 : 1)
                    } animation: { _ in .spring(response: 0.3, dampingFraction: 0.45) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(cierre.retos.filter(\.encendida).count) de \(cierre.retos.count) estrellas")
        .marcado("Cierre: estrellas")
    }

    /// Una línea de los puntos. La del reto del día dice además la racha, si ya son varios días.
    private func textoDeLinea(_ texto: String, veces: Int) -> String {
        if texto == Logro.retoDelDia.texto, cierre.racha > 1 { return "\(texto) · \(cierre.racha) días seguidos" }
        return veces > 1 ? "\(texto) × \(veces)" : texto
    }

    /// Las medallas nuevas en una línea: con nombre si son pocas.
    private var textoMedallas: String {
        let nombres = cierre.medallasNuevas.map(\.nombre)
        switch nombres.count {
        case 1: return "Medalla nueva: \(nombres[0])."
        case 2: return "Medallas nuevas: \(nombres[0]) y \(nombres[1])."
        default: return "\(nombres.count) medallas nuevas. Míralas en el castillo."
        }
    }

    private var titulo: String {
        switch cierre.resultado {
        case .victoria: return "¡Ganaste!"
        case .derrota: return "Ganó \(modelo.contrincante.nombre)"
        case .tablas: return "Tablas"
        }
    }

    private var bajada: String {
        let rival = modelo.contrincante.nombre
        switch modelo.mesa.partida.final {
        case .tiempo(let ganador):
            return ganador == modelo.mesa.humano ? "A \(rival) se le acabó el tiempo." : "Se te acabó el tiempo. Igual sumaste puntos."
        case .tiempoSinMate(let cayo):
            return cayo == modelo.mesa.humano ? "Se te acabó el tiempo, pero \(rival) ya no podía darte mate."
                                              : "Se le acabó el tiempo, pero ya no podías darle mate."
        default: break
        }
        switch cierre.resultado {
        case .victoria: return "Le diste jaque mate a \(rival)."
        case .derrota: return "Te dio jaque mate. Igual sumaste puntos."
        case .tablas: return "Nadie ganó: fue un empate con \(rival)."
        }
    }

    private var gesto: Gesto {
        switch cierre.resultado {
        case .victoria: return .festejando
        case .derrota: return .triste
        case .tablas: return .tranquilo
        }
    }

    private func tarjeta(compacta: Bool) -> some View {
        let forma = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let lineas = cierre.marcador.resumenCorto
        let retrato: CGFloat = compacta ? 56 : 76
        /// El aire entre un grupo y el siguiente, y el que separa los premios.
        let aire: CGFloat = compacta ? 10 : 14, aireChico: CGFloat = compacta ? 6 : 10
        return VStack(spacing: 0) {
            Retrato(personaje: modelo.jugador, gesto: gesto, fondo: modelo.fondoJugador, vivo: !fija)
                .frame(width: retrato, height: retrato)
            Text(titulo)
                .font(Diseno.letra(24, .bold))
                .tracking(Diseno.espaciado(-0.03, 24))
                .foregroundStyle(Diseno.tinta)
                .padding(.top, 4)
            Text(bajada)
                .font(Diseno.letra(13))
                .foregroundStyle(Diseno.gris)
                .padding(.top, 2)
            if !cierre.retos.isEmpty {
                estrellas(compacta: compacta)
                    .padding(.top, compacta ? 8 : 12)
            }

            VStack(spacing: compacta ? 2 : 4) {
                ForEach(Array(lineas.enumerated()), id: \.offset) { _, l in
                    HStack(spacing: 6) {
                        Text(textoDeLinea(l.texto, veces: l.veces))
                            .foregroundStyle(Diseno.tinta)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Spacer(minLength: 6)
                        Text("\(l.puntos)").foregroundStyle(Diseno.gris)
                    }
                    .font(Diseno.letra(12.5).monospacedDigit())
                }
            }
            .padding(.top, aire)
            Filete().padding(.vertical, compacta ? 7 : 9)
            HStack {
                Text("Puntos de esta partida")
                    .font(Diseno.letra(13, .semibold))
                    .foregroundStyle(Diseno.tinta)
                Spacer()
                Puntaje(puntos: cierre.total, tamano: 16, signo: true)
            }

            ForEach(cierre.premios) { premio in
                let puesto = modelo.perfil.puesto(premio.categoria) == premio.id
                HStack(spacing: 10) {
                    Retrato(personaje: Tienda.probar(premio, sobre: modelo.base, con: modelo.perfil), gesto: .contento,
                            fondo: modelo.fondoJugador, vivo: false)
                        .frame(width: 46, height: 46)
                    // El nombre del premio ya dice de quién es ("El monóculo de Paltosky") y va en dos renglones
                    // si hace falta: en uno solo, los nombres largos salían cortados.
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Premio")
                            .font(Diseno.letra(11.5))
                            .foregroundStyle(Diseno.gris)
                        Text(premio.nombre)
                            .font(Diseno.letra(13, .semibold))
                            .foregroundStyle(Diseno.tinta)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Button(puesto ? "Puesto" : "Ponérmelo") { modelo.alternar(premio) }
                        .marcado("Cierre: \(premio.nombre)")
                        .buttonStyle(EstiloBoton())
                        .frame(width: 92)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, compacta ? 4 : 7)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Diseno.suave))
                .padding(.top, aireChico)
            }
            if let nivel = cierre.abierto {
                let nuevo = Elenco.nivel(nivel)
                HStack(spacing: 6) {
                    Icono(glifo: .castillo, tamano: 13)
                    Text("Rival nuevo: \(nuevo.nombre), \(nuevo.quien).")
                        .font(Diseno.letra(12.5, .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(Diseno.tinta)
                .padding(.top, aireChico)
            }
            if !cierre.medallasNuevas.isEmpty {
                HStack(spacing: 6) {
                    VistaMedalla(medalla: nil, lado: 16)
                    Text(textoMedallas)
                        .font(Diseno.letra(12.5, .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(Diseno.tinta)
                .padding(.top, aireChico)
                .marcado("Cierre: medallas")
            }
            if let rango = cierre.rangoNuevo {
                HStack(spacing: 6) {
                    Estrella(tamano: 14, filo: 1)
                    Text("Subiste de rango: ahora eres \(rango.nombre).")
                        .font(Diseno.letra(12.5, .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(Diseno.tinta)
                .padding(.top, aireChico)
            }

            VStack(spacing: 8) {
                repasar
                botones
            }
            .padding(.top, aire)
        }
        .padding(.horizontal, 20)
        .padding(.top, compacta ? 10 : 14)
        .padding(.bottom, compacta ? 14 : 18)
        .frame(width: 348)
        .background(forma.fill(Color.white).shadow(color: .black.opacity(0.18), radius: 22, y: 8))
        .overlay(forma.strokeBorder(Diseno.tinta.opacity(0.14), lineWidth: 1))
    }

    /// El botón del repaso. Mientras el motor mira la partida dice cuánto lleva; sin motor, no aparece.
    @ViewBuilder private var repasar: some View {
        if modelo.repaso != nil {
            Button {
                withAnimation(Diseno.cambio) { modelo.abrirRepaso() }
            } label: {
                HStack(spacing: 6) { Icono(glifo: .lupa, tamano: 13); Text("Repasar la partida") }
            }
            .buttonStyle(EstiloBoton())
            .help("Mira la partida jugada por jugada: qué estuvo bien y qué se podía hacer mejor")
            .marcado("Cierre: Repasar")
        } else if let avance = modelo.avanceRepaso {
            Button {} label: {
                HStack(spacing: 6) {
                    Icono(glifo: .lupa, tamano: 13)
                    Text("Preparando el repaso… \(Int((avance * 100).rounded())) %").monospacedDigit()
                }
            }
            .buttonStyle(EstiloBoton())
            .disabled(true)
            .marcado("Cierre: Preparando")
        }
    }

    private var botones: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(Diseno.cambio) { modelo.irAlCastillo() }
            } label: {
                HStack(spacing: 6) { Icono(glifo: .castillo, tamano: 13); Text("Castillo") }
            }
            .buttonStyle(EstiloBoton())
            .marcado("Cierre: Castillo")

            if cierre.resultado == .victoria, let siguiente = modelo.siguienteRival {
                Button {
                    withAnimation(Diseno.cambio) { modelo.jugar(contra: siguiente.nivel) }
                } label: {
                    HStack(spacing: 6) {
                        Text("Contra \(siguiente.nombreCorto)").lineLimit(1).minimumScaleFactor(0.85)
                        Icono(glifo: .flecha, tamano: 13)
                    }
                    .padding(.horizontal, 6)
                }
                .buttonStyle(EstiloBoton(principal: true))
                .marcado("Cierre: siguiente")
            } else {
                Button {
                    withAnimation(Diseno.cambio) { modelo.revancha() }
                } label: {
                    HStack(spacing: 6) { Icono(glifo: .jugar, tamano: 12); Text("Revancha") }
                }
                .buttonStyle(EstiloBoton(principal: true))
                .marcado("Cierre: Revancha")
            }
        }
    }
}
