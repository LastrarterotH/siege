import SwiftUI

/// El panel de la derecha durante la partida: el rival arriba y quien juega abajo, cada uno con su cara y lo que dice;
/// entre los dos, cómo va la partida y los retos del rival. Todo a la vista, sin pestañas.
struct VistaPanel: View {
    let modelo: ModeloApp
    /// En las muestras dibujadas no hay tiempo: nada parpadea ni salta.
    var fija = false

    /// Las caras son lo que cuenta cómo va la partida: van grandes, para que se lean también en un monitor corriente.
    private static let ladoRetrato: CGFloat = 84

    var body: some View {
        let escena = modelo.escena
        let rival = modelo.contrincante
        VStack(alignment: .leading, spacing: 0) {
            // El rival, arriba, con lo que dice.
            HStack(spacing: 10) {
                Retrato(personaje: rival.personaje, gesto: escena.rival, fondo: rival.fondo, vivo: !fija)
                    .frame(width: Self.ladoRetrato, height: Self.ladoRetrato)
                VStack(alignment: .leading, spacing: 2) {
                    Text(rival.nombre)
                        .font(Diseno.letra(17, .semibold))
                        .foregroundStyle(Diseno.tinta)
                    // Con reloj, el suyo ocupa el lugar de quién es y qué número lleva.
                    if modelo.ritmo != nil {
                        VistaReloj(modelo: modelo, bando: modelo.mesa.humano.rival)
                            .padding(.vertical, 2)
                    } else {
                        Text(rival.quien)
                            .font(Diseno.letra(12.5))
                            .foregroundStyle(Diseno.gris)
                        Text("Rival \(rival.nivel) de \(Elenco.todos.count)")
                            .font(Diseno.letra(11.5))
                            .foregroundStyle(Diseno.gris2)
                    }
                    // Lo que el rival le lleva capturado a quien juega.
                    Capturas(tipos: modelo.mesa.partida.capturadas(por: modelo.mesa.humano.rival), bando: modelo.mesa.humano,
                             ventaja: modelo.mesa.partida.ventaja(de: modelo.mesa.humano.rival))
                        .padding(.top, 3)
                        .marcado("Capturas del rival")
                }
                .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Globo(texto: escena.dichoRival, cola: .arriba, colaEn: Self.ladoRetrato / 2)
                .padding(.top, 2)
            Filete().padding(.vertical, 12)
            estado
            Filete().padding(.vertical, 12)
            retos
            if let aviso = modelo.aviso {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Icono(glifo: .alerta, tamano: 13)
                    Text(aviso).font(Diseno.letra(12)).fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Diseno.tinta)
                .padding(.top, 8)
            }
            // Quien juega, abajo, del mismo lado que sus piezas.
            Globo(texto: modelo.dichoJugador, cola: .abajo, colaEn: Self.ladoRetrato / 2)
                .padding(.top, 8)
            HStack(spacing: 10) {
                Retrato(personaje: modelo.jugador, gesto: escena.jugador, fondo: modelo.fondoJugador, vivo: !fija)
                    .frame(width: Self.ladoRetrato, height: Self.ladoRetrato)
                VStack(alignment: .leading, spacing: 3) {
                    Text(modelo.nombreJugador)
                        .font(Diseno.letra(17, .semibold))
                        .foregroundStyle(Diseno.tinta)
                        .lineLimit(1)
                    HStack(spacing: modelo.ritmo == nil ? 5 : 9) {
                        if modelo.ritmo != nil { VistaReloj(modelo: modelo, bando: modelo.mesa.humano) }
                        // Con la partida terminada, el total ya incluye los premios del final.
                        Puntaje(puntos: modelo.cierre?.total ?? modelo.marcador.total, tamano: 13.5)
                        if modelo.ritmo == nil {
                            Text("en esta partida")
                                .font(Diseno.letra(11.5))
                                .foregroundStyle(Diseno.gris)
                                .lineLimit(1)
                        }
                    }
                    // Lo que quien juega le lleva capturado al rival.
                    Capturas(tipos: modelo.mesa.partida.capturadas(por: modelo.mesa.humano), bando: modelo.mesa.humano.rival,
                             ventaja: modelo.mesa.partida.ventaja(de: modelo.mesa.humano))
                        .padding(.top, 2)
                        .marcado("Capturas propias")
                }
                Spacer(minLength: 0)
            }
            .overlay(alignment: .topTrailing) { destello }
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: modelo.destello)
            .padding(.top, 2)
            botones
                .padding(.top, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// Los puntos que acaba de ganar una jugada, un momento junto al personaje.
    @ViewBuilder private var destello: some View {
        if let d = modelo.destello {
            Puntaje(puntos: d.puntos, tamano: 14, signo: true)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().strokeBorder(Diseno.tinta, lineWidth: Diseno.filoElegido))
                .transition(.asymmetric(insertion: .scale(scale: 0.6).combined(with: .opacity).combined(with: .offset(y: 14)),
                                        removal: .opacity.combined(with: .offset(y: -12))))
                .id(d.id)
        }
    }

    // MARK: Estado

    private var estado: some View {
        let relato = modelo.relato
        return VStack(alignment: .leading, spacing: 2) {
            Text(relato.titulo)
                .font(Diseno.letra(17, .semibold))
                .foregroundStyle(Diseno.tinta)
                .lineLimit(1)
            // Siempre ocupa su línea, tenga texto o no: el resto del panel no salta.
            Text(relato.detalle.isEmpty ? " " : relato.detalle)
                .font(Diseno.letra(12.5))
                .foregroundStyle(Diseno.gris)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Retos

    /// Los tres retos del rival, con su estrella. Ocupan el lugar que antes tenía la lista de jugadas: quien recién
    /// empieza no lee "Cf6", y la lista sigue estando en el repaso.
    private var retos: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Rotulo(texto: "Retos")
                Spacer(minLength: 6)
                Text("Toca uno para saber por qué")
                    .font(Diseno.letra(11))
                    .foregroundStyle(Diseno.gris2)
                    .lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(modelo.retos) { r in
                    FilaReto(reto: r.reto, estado: r.estado, teniaEstrella: r.teniaEstrella, elegido: modelo.pista?.reto == r.id,
                             vivo: !fija) {
                        modelo.pedirPista(r.reto)
                    }
                }
            }
            // El reto del día: se cumple contra cualquier rival.
            let dia = modelo.retoDelDiaEnJuego
            let racha = modelo.racha
            HStack(alignment: .firstTextBaseline) {
                Rotulo(texto: "Reto del día")
                Spacer(minLength: 6)
                if racha > 0 {
                    Text(racha == 1 ? "1 día de racha" : "\(racha) días de racha")
                        .font(Diseno.letra(11))
                        .foregroundStyle(Diseno.gris2)
                        .lineLimit(1)
                }
            }
            .padding(.top, 4)
            FilaReto(reto: dia.reto, estado: dia.estado, teniaEstrella: dia.teniaEstrella, elegido: modelo.pista?.reto == dia.id,
                     vivo: !fija) {
                modelo.pedirPista(dia.reto)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Pase lo que pase con el tamaño de la ventana, los retos no se montan sobre los botones.
        .clipped()
    }

    // MARK: Botones

    @ViewBuilder private var botones: some View {
        if modelo.confirmando {
            let puntos = modelo.marcador.total
            VStack(alignment: .leading, spacing: 8) {
                Text(puntos > 0 ? "¿Empezar de nuevo? Los \(puntos) puntos de esta partida se pierden. Tus estrellas se guardan."
                                : "¿Dejar esta partida y empezar de nuevo?")
                    .font(Diseno.letra(12.5))
                    .foregroundStyle(Diseno.tinta)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button("Seguir jugando") { modelo.confirmando = false }
                        .buttonStyle(EstiloBoton())
                    Button {
                        withAnimation(Diseno.deslizar) { modelo.nueva() }
                    } label: {
                        HStack(spacing: 6) { Icono(glifo: .jugar, tamano: 12); Text("De nuevo") }
                    }
                    .buttonStyle(EstiloBoton(principal: true))
                }
            }
        } else {
            HStack(spacing: 8) {
                Button {
                    withAnimation(Diseno.deslizar) { modelo.deshacer() }
                } label: {
                    HStack(spacing: 6) { Icono(glifo: .deshacer, tamano: 13); Text("Deshacer") }
                }
                .buttonStyle(EstiloBoton())
                .disabled(!modelo.puedeDeshacer)
                .help(modelo.ritmo == nil ? "Vuelve atrás tu última jugada" : "Con reloj no se deshace, como en un torneo")
                .marcado("Deshacer")

                Button {
                    withAnimation(Diseno.cambio) { modelo.irAlCastillo() }
                } label: {
                    HStack(spacing: 6) { Icono(glifo: .castillo, tamano: 13); Text("Castillo") }
                }
                .buttonStyle(EstiloBoton())
                .help(modelo.ritmo == nil ? "Vuelve al castillo. La partida queda guardada" : "Vuelve al castillo. El reloj queda en pausa")
                .marcado("Castillo")
            }
        }
    }
}

/// La ventana entera, en una de sus tres partes: el castillo, la partida o el personaje.
struct VistaMesa: View {
    let modelo: ModeloApp
    var fija = false

    var body: some View {
        GeometryReader { geo in
            let d = Disposicion(geo.size)
            ZStack(alignment: .topLeading) {
                switch modelo.lugar {
                case .partida:
                    coordenadas(d.tablero)
                    if let repaso = modelo.repaso, let i = modelo.repasando, i < repaso.jugadas.count,
                       i + 1 < modelo.mesa.partida.posiciones.count {
                        // El repaso: el tablero vuelve a una jugada ya hecha y el panel la explica.
                        TableroRepaso(repaso: repaso, indice: i, abajo: modelo.mesa.humano, lado: d.tablero.width, fija: fija,
                                      explicada: modelo.explicada) { letrero in
                            withAnimation(Diseno.cambio) { modelo.explicar(letrero) }
                        }
                            .offset(x: d.tablero.minX, y: d.tablero.minY)
                        PanelRepaso(modelo: modelo, repaso: repaso, indice: i, apretado: d.panel.height < 600, fija: fija)
                            .frame(width: d.panel.width, height: d.panel.height)
                            .offset(x: d.panel.minX, y: d.panel.minY)
                    } else {
                        VistaTablero(modelo: modelo, lado: d.tablero.width, fija: fija)
                            .offset(x: d.tablero.minX, y: d.tablero.minY)
                        if let cierre = modelo.cierre {
                            VistaCierre(modelo: modelo, cierre: cierre, fija: fija)
                                .frame(width: d.tablero.width, height: d.tablero.height)
                                .offset(x: d.tablero.minX, y: d.tablero.minY)
                                .transition(.opacity)
                        }
                        VistaPanel(modelo: modelo, fija: fija)
                            .frame(width: d.panel.width, height: d.panel.height)
                            .offset(x: d.panel.minX, y: d.panel.minY)
                    }
                case .castillo:
                    VistaCastillo(modelo: modelo, disposicion: d, fija: fija)
                case .personaje:
                    VistaVestidor(modelo: modelo, disposicion: d, fija: fija)
                case .medallas:
                    VistaMedallas(modelo: modelo, disposicion: d, fija: fija)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .background(Color.white)
        .environment(\.colorScheme, .light)
        // Solo en el ensayo con clics: deja anotado dónde quedó cada botón, medido en la ventana.
        .overlayPreferenceValue(ClaveMarcos.self) { anclas in
            if EnsayoGestos.observado === modelo {
                GeometryReader { geo in
                    let marcos = anclas.mapValues { geo[$0] }
                    Color.clear
                        .onAppear { EnsayoGestos.marcos = marcos }
                        .onChange(of: marcos) { _, nuevos in EnsayoGestos.marcos = nuevos }
                }
                .allowsHitTesting(false)
            }
        }
    }

    /// Los números de las filas a la izquierda del tablero y las letras de las columnas debajo, en el margen.
    private func coordenadas(_ tablero: CGRect) -> some View {
        let abajo = modelo.mesa.humano
        let lado = tablero.width
        return Canvas { ctx, _ in
            for i in 0..<8 {
                let c = Casilla(columna: i, fila: i)
                let r = Tablero.rect(c, lado: lado, abajo: abajo).offsetBy(dx: tablero.minX, dy: tablero.minY)
                let numero = Text(String(i + 1)).font(Diseno.letra(10.5, .medium)).foregroundStyle(Diseno.gris2)
                ctx.draw(numero, at: CGPoint(x: tablero.minX - Disposicion.margen / 2, y: r.midY), anchor: .center)
                let letra = Text(c.letraColumna).font(Diseno.letra(10.5, .medium)).foregroundStyle(Diseno.gris2)
                ctx.draw(letra, at: CGPoint(x: r.midX, y: tablero.maxY + Disposicion.margen / 2 - 1), anchor: .center)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
