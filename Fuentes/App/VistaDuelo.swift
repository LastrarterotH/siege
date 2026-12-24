import SwiftUI

/// El panel derecho del castillo: quien juega y el rival elegido, frente a frente, con un reloj de ajedrez entre los dos.
/// En el reloj se elige el tiempo y se cambian los colores. Debajo, los retos, el premio y el botón de jugar.
struct VistaDuelo: View {
    let modelo: ModeloApp
    let alto: CGFloat
    var fija = false
    /// Hay una partida a medias con este rival, pero se pidió empezar otra.
    @State private var otra = false
    @State private var encimaDeMi = false

    private static let cara: CGFloat = 108
    static let ancho: CGFloat = 252

    var body: some View {
        let r = Elenco.nivel(modelo.elegido)
        let abierto = modelo.abierto(r.nivel)
        let aMedias = modelo.partidaAMedias && modelo.nivel == r.nivel && !otra
        // Con la ventana en su tamaño mínimo todo va un poco más junto.
        let apretado = alto < 600
        VStack(spacing: 0) {
            Globo(texto: abierto ? r.frase(.saludo) : "Todavía no llegas hasta mí.", cola: .abajo, colaEn: Self.ancho - Self.cara / 2)
            HStack(alignment: .top, spacing: 0) {
                yo
                Text("vs")
                    .font(Diseno.letra(15, .bold))
                    .foregroundStyle(Diseno.gris2)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Self.cara / 2 - 9)
                luchador(r.nombre, r.quien) {
                    Retrato(personaje: r.personaje, gesto: r.gesto, fondo: r.fondo, apagado: !abierto, vivo: !fija)
                } pie: {
                    TresEstrellas(ganadas: modelo.perfil.estrellas(deNivel: r.nivel), tamano: 13)
                }
                .help(r.comoJuega)
            }
            .padding(.top, 2)
            if abierto {
                RelojDeMesa(modelo: modelo, enPausa: aMedias)
                    .padding(.top, apretado ? 10 : 16)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Retos.de(nivel: r.nivel)) { reto in
                    FilaReto(reto: reto, teniaEstrella: modelo.perfil.tieneEstrella(reto), alto: apretado ? 24 : 27, vivo: !fija)
                }
                premio(r, alto: apretado ? 24 : 27)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, abierto ? (apretado ? 6 : 12) : 24)
            Spacer(minLength: 4)
            if abierto { botones(r, aMedias: aMedias) } else { cerrado(r) }
        }
        .onChange(of: modelo.elegido) { otra = false }
    }

    // MARK: Los dos

    /// Quien juega. Su retrato es el botón para cambiar cómo es y gastar los puntos.
    private var yo: some View {
        Button { modelo.irAPersonaje() } label: {
            luchador(modelo.nombreJugador, modelo.perfil.rango.nombre) {
                Retrato(personaje: modelo.jugador, gesto: .contento, fondo: modelo.fondoJugador, vivo: !fija)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "pencil")
                            .font(Diseno.letra(12, .bold))
                            .foregroundStyle(encimaDeMi ? Color.white : Diseno.tinta)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(encimaDeMi ? Diseno.tinta : Color.white))
                            .overlay(Circle().strokeBorder(Diseno.tinta, lineWidth: Diseno.filoElegido))
                    }
            } pie: {
                Puntaje(puntos: modelo.perfil.puntos, tamano: 12.5)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { encimaDeMi = $0 }
        .help("Cambia cómo es tu personaje y usa tus puntos en la tienda. \(ayudaDeRango)")
        .accessibilityLabel("Mi personaje: \(modelo.nombreJugador), \(modelo.perfil.rango.nombre), \(modelo.perfil.puntos) puntos")
        .marcado("Mi personaje")
    }

    private func luchador<R: View, P: View>(_ nombre: String, _ quien: String, @ViewBuilder retrato: () -> R,
                                            @ViewBuilder pie: () -> P) -> some View {
        VStack(spacing: 0) {
            retrato().frame(width: Self.cara, height: Self.cara)
            Text(nombre)
                .font(Diseno.letra(14, .semibold))
                .foregroundStyle(Diseno.tinta)
                .minimumScaleFactor(0.75)
                .padding(.top, 5)
            Text(quien)
                .font(Diseno.letra(11.5))
                .foregroundStyle(Diseno.gris)
            pie().frame(height: 16).padding(.top, 2)
        }
        .lineLimit(1)
        .frame(width: Self.cara)
    }

    /// Cuánto falta para el rango que sigue. El rango sube con las estrellas de los retos.
    private var ayudaDeRango: String {
        guard let sigue = modelo.perfil.rango.siguiente else { return "Tienes todas las estrellas: el rango más alto." }
        let faltan = sigue.desde - modelo.perfil.totalDeEstrellas
        return "Con \(faltan) \(faltan == 1 ? "estrella" : "estrellas") más subes a \(sigue.nombre)."
    }

    // MARK: El premio

    @ViewBuilder private func premio(_ r: Contrincante, alto: CGFloat) -> some View {
        // En minúscula: "Gánale y te llevas la mitra de Fray Sesgo". El jefe final trae dos prendas: van en dos renglones.
        let premios = Tienda.premios(deNivel: r.nivel).map { $0.nombre.prefix(1).lowercased() + $0.nombre.dropFirst() }
        if !premios.isEmpty {
            let ya = modelo.perfil.vencidos.contains(r.nivel)
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Image(systemName: ya ? "checkmark" : "gift.fill")
                    .font(Diseno.letra(12, .semibold))
                    .foregroundStyle(ya ? Diseno.gris : Diseno.rojo)
                    .frame(width: 16)
                Text((ya ? "Le ganaste " : "Gánale y te llevas ") + premios.joined(separator: " y "))
                    .font(Diseno.letra(12))
                    .foregroundStyle(Diseno.gris)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, -5)
            .padding(.leading, 5)
            .padding(.top, premios.count > 1 ? 5 : 0)
            .frame(minHeight: alto)
        }
    }

    // MARK: Jugar

    @ViewBuilder private func botones(_ r: Contrincante, aMedias: Bool) -> some View {
        VStack(spacing: 6) {
            if aMedias {
                grande("Seguir la partida", marca: "Seguir") { modelo.seguir() }
                chico("Empezar otra") { otra = true }
            } else {
                grande("Jugar", marca: "Jugar contra \(r.nombre)") { modelo.jugar(contra: r.nivel) }
                if otra { chico("Volver a la partida a medias") { otra = false } }
            }
        }
    }

    private func grande(_ texto: String, marca: String, _ accion: @escaping () -> Void) -> some View {
        Button { withAnimation(Diseno.cambio) { accion() } } label: {
            HStack(spacing: 8) { Icono(glifo: .jugar, tamano: 15); Text(texto) }
        }
        .buttonStyle(EstiloJugar())
        .accessibilityLabel(marca)
        .marcado(marca)
    }

    private func chico(_ texto: String, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Text(texto)
                .font(Diseno.letra(12.5, .medium))
                .foregroundStyle(Diseno.gris)
                .frame(maxWidth: .infinity)
                .frame(height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .marcado(texto)
    }

    private func cerrado(_ r: Contrincante) -> some View {
        HStack(spacing: 7) {
            Icono(glifo: .candado, tamano: 13)
            Text("Primero vence a \(Elenco.nivel(r.nivel - 1).nombre)").lineLimit(1).minimumScaleFactor(0.8)
        }
        .font(Diseno.letra(13.5, .medium))
        .foregroundStyle(Diseno.gris)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Diseno.suave))
    }
}

/// El botón grande del castillo.
private struct EstiloJugar: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .font(Diseno.letra(16, .bold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(forma.fill(Diseno.rojo))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(forma)
    }
}

/// Un reloj de ajedrez como los de mesa: una cara para cada uno, del lado de su personaje, y arriba sus dos botones.
/// Tocar el tiempo abre el menú de ritmos; el botón del medio cambia los colores.
struct RelojDeMesa: View {
    let modelo: ModeloApp
    /// Hay una partida a medias: muestra sus colores y el tiempo que quedaba, y no se cambia nada.
    let enPausa: Bool
    @State private var encimaDelTiempo = false
    @State private var encimaDelCambio = false

    var body: some View {
        let mio = enPausa ? modelo.mesa.humano : modelo.bandoElegido
        // El botón levantado es el de quien juega ahora, como en un reloj de verdad.
        let turno = enPausa ? modelo.mesa.partida.actual.turno : .blancas
        let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(spacing: 0) {
            HStack { pulsador(mio == turno); Spacer(); pulsador(mio != turno) }
                .padding(.horizontal, 34)
            VStack(spacing: 0) {
                HStack(spacing: 40) { tiempo(mio); tiempo(mio.rival) }
                    .contentShape(Rectangle())
                    .onTapGesture { abrirMenu() }
                HStack(spacing: 0) { color(mio); color(mio.rival) }
                    .padding(.top, 5)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .overlay { if !enPausa { cambio(mio) } }
            .background(forma.fill(Diseno.suave))
            .overlay(forma.strokeBorder(Diseno.tinta, lineWidth: Diseno.filoElegido))
            renglon
        }
    }

    private func pulsador(_ levantado: Bool) -> some View {
        UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
            .fill(Diseno.tinta)
            .frame(width: 40, height: levantado ? 9 : 5)
            .frame(height: 9, alignment: .bottom)
            .accessibilityHidden(true)
    }

    private func tiempo(_ b: Bando) -> some View {
        let ritmo = enPausa ? modelo.ritmo : modelo.ritmoElegido
        let texto = ritmo.map { Reloj.texto(enPausa ? (modelo.segundos[b] ?? 0) : Int($0.base)) }
        let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return Text(texto ?? "--:--")
            .font(Diseno.letra(20, .semibold).monospacedDigit())
            .foregroundStyle(texto == nil ? Diseno.apagado : Diseno.tinta)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(forma.fill(encimaDelTiempo && !enPausa ? Diseno.hover : Color.white))
            .overlay(forma.strokeBorder(Diseno.linea, lineWidth: Diseno.filo))
            .onHover { encimaDelTiempo = $0 }
            .accessibilityHidden(true)
    }

    private func color(_ b: Bando) -> some View {
        HStack(spacing: 3) {
            VistaPieza(pieza: Pieza(bando: b, tipo: .peon)).frame(width: 18, height: 18).accessibilityHidden(true)
            Text(b == .blancas ? "Blancas" : "Negras").font(Diseno.letra(12, .medium)).foregroundStyle(Diseno.tinta)
        }
        .frame(maxWidth: .infinity)
    }

    private func cambio(_ mio: Bando) -> some View {
        Button { withAnimation(Diseno.cambio) { modelo.bandoElegido = mio.rival } } label: {
            Image(systemName: "arrow.left.arrow.right")
                .font(Diseno.letra(12, .bold))
                .foregroundStyle(encimaDelCambio ? Color.white : Diseno.tinta)
                .frame(width: 30, height: 30)
                .background(Circle().fill(encimaDelCambio ? Diseno.tinta : Color.white))
                .overlay(Circle().strokeBorder(Diseno.tinta, lineWidth: Diseno.filoElegido))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { encimaDelCambio = $0 }
        .help("Cambia los colores")
        .accessibilityLabel("Juegas con \(mio == .blancas ? "blancas" : "negras"). Cambiar los colores")
        .marcado("Cambiar los colores")
    }

    /// Debajo del reloj, con palabras: qué ritmo es. Es lo que dice que ahí se elige.
    @ViewBuilder private var renglon: some View {
        if enPausa {
            Text("Partida en pausa")
                .font(Diseno.letra(12.5, .medium))
                .foregroundStyle(Diseno.gris)
                .frame(height: 28)
        } else {
            let texto = modelo.ritmoElegido.map(MenuReloj.titulo) ?? "Sin reloj"
            Button(action: abrirMenu) {
                HStack(spacing: 5) {
                    Text(texto)
                    Image(systemName: "chevron.down").font(Diseno.letra(9.5, .bold))
                }
                .font(Diseno.letra(12.5, .medium))
                .foregroundStyle(encimaDelTiempo ? Diseno.tinta : Diseno.gris)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { encimaDelTiempo = $0 }
            .help("Elige si la partida se juega con reloj de torneo")
            .accessibilityLabel("Reloj: \(texto)")
            .marcado("Elegir el reloj")
        }
    }

    private func abrirMenu() {
        guard !enPausa else { return }
        let menu = MenuReloj.menu(modelo)
        menu.popUp(positioning: menu.items.first { $0.state == .on }, at: NSEvent.mouseLocation, in: nil)
    }
}
