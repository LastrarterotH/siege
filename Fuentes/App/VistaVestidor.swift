import SwiftUI

/// "Mi personaje": cómo es (gratis y cuando se quiera) y qué lleva puesto (se compra con puntos o lo regala un rival).
/// A la izquierda, todo lo que se puede elegir; a la derecha, el personaje en grande con lo que se está probando.
struct VistaVestidor: View {
    let modelo: ModeloApp
    let disposicion: Disposicion
    var fija = false
    /// Para las muestras dibujadas: la sección de la tienda y el artículo que se ven elegidos.
    var seccionInicial: Categoria = .sombrero
    var probandoInicial: Articulo?

    @State private var seccion: Categoria?
    @State private var probando: Articulo?
    @State private var nombre: String?

    private var seccionActual: Categoria { seccion ?? seccionInicial }

    /// Las caras y los peinados se eligen en primer plano, en fichas llenas del color del personaje: a este tamaño, con
    /// el cuerpo entero la cara no se distingue. El peinado se ve entero; la cara, más de cerca.
    private static let planoDePeinado: CGFloat = 1.25, planoDeCara: CGFloat = 1.4
    private static let anchoRotulo: CGFloat = 58, huecoOpcion: CGFloat = 4
    /// Lo que el aro del color elegido sobresale del círculo. En la primera pantalla la fila se corre eso a la izquierda,
    /// para que los círculos queden a plomo con su rótulo.
    private static let aroDeColor: CGFloat = 4
    /// El lado de cada opción de peinado: el mayor con que caben todas en una fila.
    private var ladoOpcion: CGFloat {
        let n = CGFloat(Vestidor.peinados.count)
        let libre = disposicion.tablero.width - Self.anchoRotulo - Self.huecoOpcion * n
        return max(30, min(46, (libre / n).rounded(.down)))
    }
    private var articuloActual: Articulo? { probando ?? probandoInicial }

    var body: some View {
        let area = disposicion.tablero, panel = disposicion.panel
        ZStack(alignment: .topLeading) {
            Group {
                if modelo.creado { opciones } else { crear }
            }
                .frame(width: area.width, height: area.height, alignment: .topLeading)
                .offset(x: area.minX, y: area.minY)
            espejo
                .frame(width: panel.width, height: panel.height, alignment: .topLeading)
                .offset(x: panel.minX, y: panel.minY)
        }
    }

    // MARK: Lo que se elige

    private var opciones: some View {
        let base = modelo.base
        let fondo = modelo.fondoJugador
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(modelo.creado ? "Mi personaje" : "Crea tu personaje")
                    .font(Diseno.letra(26, .bold))
                    .tracking(Diseno.espaciado(-0.03, 26))
                    .foregroundStyle(Diseno.tinta)
                Spacer()
                Puntaje(puntos: modelo.perfil.puntos, tamano: 17)
            }

            fila("Cara") {
                ForEach(Vestidor.rostros, id: \.self) { r in
                    let p = base.con { $0.rostro = r }
                    Muestra(elegida: base.rostro == r, lado: ladoOpcion + 12, fondo: fondo) { modelo.retocar { $0.rostro = r } } contenido: {
                        // Lo que cambia es la forma de la cara: se mira más de cerca que el peinado.
                        Retrato(personaje: p, fondo: fondo, vivo: false, acercar: Self.planoDeCara, ficha: 46)
                    }
                }
            }
            .padding(.top, 12)
            fila("Peinado") {
                ForEach(Vestidor.peinados, id: \.self) { peinado in
                    let p = base.con { $0.peinado = peinado }
                    Muestra(elegida: base.peinado == peinado, lado: ladoOpcion, fondo: fondo) { modelo.retocar { $0.peinado = peinado } } contenido: {
                        Retrato(personaje: p, fondo: fondo, vivo: false, acercar: Self.planoDePeinado, ficha: 40)
                    }
                }
            }
            .padding(.top, 6)
            HStack(alignment: .top, spacing: 0) {
                fila("Piel") { colores(Vestidor.pieles, elegido: base.piel) { c in modelo.retocar { $0.piel = c } } }
                    .frame(maxWidth: .infinity, alignment: .leading)
                fila("Ojos", ancho: 44) {
                    colores(Vestidor.ojos, elegido: base.ojos) { c in modelo.retocar { $0.ojos = c } }
                    Button { modelo.retocar { $0.pestanas.toggle() } } label: {
                        Text("Pestañas")
                            .font(Diseno.letra(11.5, .medium))
                            .foregroundStyle(base.pestanas ? Color.white : Diseno.tinta)
                            .padding(.horizontal, 8)
                            .frame(height: 22)
                            .background(Capsule().fill(base.pestanas ? Diseno.tinta : Color.white))
                            .overlay(Capsule().strokeBorder(base.pestanas ? Color.clear : Diseno.linea, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, 8)
            HStack(alignment: .top, spacing: 0) {
                fila("Pelo") { colores(Vestidor.pelos, elegido: base.pelo) { c in modelo.retocar { $0.pelo = c } } }
                    .frame(maxWidth: .infinity, alignment: .leading)
                fila("Polera", ancho: 44) {
                    colores(Vestidor.poleras, elegido: base.colorRopa) { c in modelo.retocar { $0.colorRopa = c } }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, 8)

            Filete().padding(.vertical, 14)
            tienda
        }
    }

    // MARK: Crear el personaje

    /// Las medidas de la primera pantalla: fichas grandes, seis por fila, y lo que sobra de alto repartido entre secciones.
    private struct MedidasCrear {
        static let porFila = 6
        static let hueco: CGFloat = 8, titulo: CGFloat = 32, rotulo: CGFloat = 22, punto: CGFloat = 24
        /// Una fila de colores: su rótulo y los círculos con su aro.
        static let colores = rotulo + punto + 8
        let lado: CGFloat
        let aire: CGFloat

        init(_ area: CGSize) {
            let n = CGFloat(Self.porFila)
            // Fijo: el título, los rótulos de cara y peinado, el hueco entre las dos filas de peinados y dos filas de colores.
            let fijo = Self.titulo + 2 * Self.rotulo + Self.hueco + 2 * Self.colores
            let aLoAncho = (area.width - (n - 1) * Self.hueco) / n
            let aLoAlto = (area.height - fijo - 4 * 12) / 3
            lado = max(56, min(aLoAncho, aLoAlto).rounded(.down))
            // Cuatro respiros iguales, entre el título y cada sección. En una ventana muy grande no se estiran más.
            aire = max(12, min(40, ((area.height - fijo - 3 * lado) / 4).rounded(.down)))
        }
    }

    /// La primera vez no hay tienda: todavía no hay puntos ni premios, y lo que toca es elegir cómo es el personaje.
    /// Son las mismas opciones de "Mi personaje", en grande y con todo el lugar para ellas.
    private var crear: some View {
        let base = modelo.base
        let fondo = modelo.fondoJugador
        let m = MedidasCrear(disposicion.tablero.size)
        let hueco = MedidasCrear.hueco
        return VStack(alignment: .leading, spacing: 0) {
            Text("Crea tu personaje")
                .font(Diseno.letra(26, .bold))
                .tracking(Diseno.espaciado(-0.03, 26))
                .foregroundStyle(Diseno.tinta)
                .frame(height: MedidasCrear.titulo, alignment: .top)

            seccion("Cara") {
                HStack(spacing: hueco) {
                    ForEach(Vestidor.rostros, id: \.self) { r in
                        let p = base.con { $0.rostro = r }
                        Muestra(elegida: base.rostro == r, lado: m.lado, fondo: fondo, radio: 12) { modelo.retocar { $0.rostro = r } } contenido: {
                            // Un poco más arriba que en la ficha chica: a este tamaño el borde de abajo cortaba justo
                            // el cuello de la polera y dejaba unas astillas azules.
                            Retrato(personaje: p, fondo: fondo, vivo: false, acercar: Self.planoDeCara, ficha: 43)
                        }
                        .marcado("Cara \(r)")
                    }
                }
            }
            .padding(.top, m.aire)
            seccion("Peinado") {
                VStack(alignment: .leading, spacing: hueco) {
                    ForEach(0..<2, id: \.self) { f in
                        HStack(spacing: hueco) {
                            ForEach(Vestidor.peinados.dropFirst(f * MedidasCrear.porFila).prefix(MedidasCrear.porFila), id: \.self) { peinado in
                                let p = base.con { $0.peinado = peinado }
                                Muestra(elegida: base.peinado == peinado, lado: m.lado, fondo: fondo, radio: 12) {
                                    modelo.retocar { $0.peinado = peinado }
                                } contenido: {
                                    Retrato(personaje: p, fondo: fondo, vivo: false, acercar: Self.planoDePeinado, ficha: 40)
                                }
                                .marcado("Peinado \(peinado)")
                            }
                        }
                    }
                }
            }
            .padding(.top, m.aire)
            HStack(alignment: .top, spacing: 0) {
                seccion("Piel") {
                    HStack(spacing: 2) { colores(Vestidor.pieles, elegido: base.piel, punto: MedidasCrear.punto) { c in modelo.retocar { $0.piel = c } } }
                        .padding(.leading, -Self.aroDeColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                seccion("Ojos") {
                    HStack(spacing: 2) {
                        colores(Vestidor.ojos, elegido: base.ojos, punto: MedidasCrear.punto) { c in modelo.retocar { $0.ojos = c } }
                        Button { modelo.retocar { $0.pestanas.toggle() } } label: {
                            Text("Pestañas")
                                .font(Diseno.letra(12.5, .medium))
                                .foregroundStyle(base.pestanas ? Color.white : Diseno.tinta)
                                .padding(.horizontal, 10)
                                .frame(height: 26)
                                .background(Capsule().fill(base.pestanas ? Diseno.tinta : Color.white))
                                .overlay(Capsule().strokeBorder(base.pestanas ? Color.clear : Diseno.linea, lineWidth: 1))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .padding(.leading, 6)
                        .marcado("Pestañas")
                    }
                    .padding(.leading, -Self.aroDeColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, m.aire)
            HStack(alignment: .top, spacing: 0) {
                seccion("Pelo") {
                    HStack(spacing: 2) { colores(Vestidor.pelos, elegido: base.pelo, punto: MedidasCrear.punto) { c in modelo.retocar { $0.pelo = c } } }
                        .padding(.leading, -Self.aroDeColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                seccion("Polera") {
                    HStack(spacing: 2) {
                        colores(Vestidor.poleras, elegido: base.colorRopa, punto: MedidasCrear.punto) { c in modelo.retocar { $0.colorRopa = c } }
                    }
                    .padding(.leading, -Self.aroDeColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, m.aire)
        }
    }

    /// Una sección de la primera pantalla: su rótulo arriba y lo que se elige debajo.
    private func seccion<Contenido: View>(_ rotulo: String, @ViewBuilder _ contenido: () -> Contenido) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(rotulo)
                .font(Diseno.letra(12.5, .medium))
                .foregroundStyle(Diseno.gris)
                .frame(height: MedidasCrear.rotulo, alignment: .top)
            contenido()
        }
    }

    private func fila<Contenido: View>(_ rotulo: String, ancho: CGFloat = 58, @ViewBuilder _ contenido: () -> Contenido) -> some View {
        HStack(spacing: 4) {
            Text(rotulo)
                .font(Diseno.letra(11.5))
                .foregroundStyle(Diseno.gris)
                .frame(width: ancho, alignment: .leading)
            contenido()
        }
    }

    private func colores(_ lista: [UInt32], elegido: UInt32, punto: CGFloat = 18, _ elegir: @escaping (UInt32) -> Void) -> some View {
        ForEach(lista, id: \.self) { c in
            Button { elegir(c) } label: {
                ZStack {
                    Circle().fill(Diseno.color(c)).frame(width: punto, height: punto)
                    Circle().strokeBorder(Diseno.tinta.opacity(0.18), lineWidth: 1).frame(width: punto, height: punto)
                    Circle().strokeBorder(c == elegido ? Diseno.tinta : Color.clear, lineWidth: Diseno.filoElegido)
                        .frame(width: punto + 8, height: punto + 8)
                }
                .frame(width: punto + 8, height: punto + 8)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(c == elegido ? .isSelected : [])
        }
    }

    // MARK: La tienda

    private var tienda: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text("Tienda")
                    .font(Diseno.letra(15, .semibold))
                    .foregroundStyle(Diseno.tinta)
                    .padding(.trailing, 4)
                ForEach(Categoria.allCases, id: \.self) { c in
                    let elegida = c == seccionActual
                    Button { seccion = c } label: {
                        Text(c.titulo)
                            .font(Diseno.letra(12, elegida ? .semibold : .medium))
                            .foregroundStyle(elegida ? Color.white : Diseno.tinta)
                            .padding(.horizontal, 9)
                            .frame(height: 24)
                            .background(Capsule().fill(elegida ? Diseno.tinta : Color.white))
                            .overlay(Capsule().strokeBorder(elegida ? Color.clear : Diseno.linea, lineWidth: 1))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(elegida ? .isSelected : [])
                    .marcado(c.titulo)
                }
                Spacer(minLength: 0)
            }
            GeometryReader { geo in
                let hueco: CGFloat = 8
                let columnas = 5
                let ancho = (geo.size.width - CGFloat(columnas - 1) * hueco) / CGFloat(columnas)
                let alto = (geo.size.height - hueco) / 2
                let articulos = Tienda.de(seccionActual)
                VStack(alignment: .leading, spacing: hueco) {
                    ForEach(0..<2, id: \.self) { f in
                        HStack(spacing: hueco) {
                            ForEach(articulos.dropFirst(f * columnas).prefix(columnas)) { a in
                                celda(a).frame(width: ancho, height: alto).marcado(a.nombre)
                            }
                        }
                    }
                }
            }
            .padding(.top, 10)
        }
    }

    private func celda(_ a: Articulo) -> some View {
        let perfil = modelo.perfil
        let tiene = perfil.tiene(a)
        let puesto = perfil.puesto(a.categoria) == a.id
        let cerrado = a.premioDeNivel != nil && !tiene
        return CeldaArticulo(elegida: articuloActual == a) {
            // Otro toque en lo que ya se está mirando lo suelta.
            probando = probando == a ? nil : a
        } contenido: {
            VStack(spacing: 0) {
                Retrato(personaje: Tienda.probar(a, sobre: modelo.base, con: perfil), fondo: modelo.fondoJugador, apagado: cerrado, vivo: false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(a.nombre)
                    .font(Diseno.letra(11.5, .medium))
                    .foregroundStyle(cerrado ? Diseno.gris : Diseno.tinta)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.85)
                    .frame(height: 29)
                Group {
                    if puesto {
                        HStack(spacing: 3) { Icono(glifo: .listo, tamano: 11); Text("Puesto") }
                            .font(Diseno.letra(11.5, .semibold))
                            .foregroundStyle(Diseno.tinta)
                    } else if tiene {
                        Text("Tuyo").font(Diseno.letra(11.5, .medium)).foregroundStyle(Diseno.gris)
                    } else if cerrado {
                        HStack(spacing: 3) { Icono(glifo: .candado, tamano: 10); Text("Premio") }
                            .font(Diseno.letra(11.5))
                            .foregroundStyle(Diseno.gris2)
                    } else {
                        Puntaje(puntos: a.precio, tamano: 12, apagado: perfil.puntos < a.precio)
                    }
                }
                .frame(height: 16)
            }
        }
    }

    // MARK: El espejo

    private var espejo: some View {
        let articulo = articuloActual
        let personaje = articulo.map { Tienda.probar($0, sobre: modelo.base, con: modelo.perfil) } ?? modelo.jugador
        let lado = min(210, (disposicion.panel.height * 0.36).rounded())
        return VStack(alignment: .leading, spacing: 0) {
            Retrato(personaje: personaje, gesto: articulo == nil ? .tranquilo : .contento, fondo: modelo.fondoJugador, vivo: !fija)
                .frame(width: lado, height: lado)
                // El ensayo lee aquí qué sombrero se ve en el espejo, que no siempre es el que lleva puesto.
                .marcado("Espejo: sombrero \(personaje.sombrero)")
                .frame(maxWidth: .infinity)
            campoDelNombre
                .font(Diseno.letra(19, .semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Diseno.suave))
                .padding(.top, 8)

            Filete().padding(.vertical, 14)
            if let articulo {
                prueba(articulo)
            } else {
                Text(modelo.creado ? "Toca algo de la tienda para probártelo." : "Elige cómo es y ponle un nombre.")
                    .font(Diseno.letra(13, .medium))
                    .foregroundStyle(Diseno.tinta)
                Text(modelo.creado
                     ? "Los puntos se ganan jugando: por capturar, por dar jaque y por ganar. Cada rival te regala algo suyo la primera vez que le ganas."
                     : "Jugando vas a ganar puntos y premios para vestirlo: sombreros, lentes, capas y más. Puedes volver aquí cuando quieras.")
                    .font(Diseno.letra(12.5))
                    .foregroundStyle(Diseno.gris)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
            }
            Spacer(minLength: 8)
            Button {
                withAnimation(Diseno.cambio) { modelo.cerrarPersonaje() }
            } label: {
                HStack(spacing: 6) { Icono(glifo: modelo.creado ? .listo : .flecha, tamano: 13); Text(modelo.creado ? "Listo" : "Al castillo") }
            }
            // Un solo botón rojo a la vez: si hay algo por comprar, el rojo es ese.
            .buttonStyle(EstiloBoton(principal: !(articulo.map { modelo.perfil.puedeComprar($0) } ?? false)))
            .marcado(modelo.creado ? "Listo" : "Al castillo")
        }
    }

    /// Donde se escribe el nombre. En las muestras dibujadas va como texto: un campo de verdad no se puede dibujar a PNG.
    @ViewBuilder private var campoDelNombre: some View {
        if fija {
            Text(modelo.perfil.nombre.isEmpty ? "Tu nombre" : modelo.perfil.nombre)
                .foregroundStyle(modelo.perfil.nombre.isEmpty ? Diseno.gris2 : Diseno.tinta)
        } else {
            TextField("Tu nombre", text: Binding(get: { nombre ?? modelo.perfil.nombre },
                                                 set: { nombre = String($0.prefix(14)); modelo.nombrar($0) }))
                .textFieldStyle(.plain)
                .foregroundStyle(Diseno.tinta)
                .accessibilityLabel("El nombre de tu personaje")
        }
    }

    /// Lo que se está probando: qué es, qué falta para tenerlo y el botón que corresponde.
    @ViewBuilder private func prueba(_ a: Articulo) -> some View {
        let perfil = modelo.perfil
        let tiene = perfil.tiene(a)
        let puesto = perfil.puesto(a.categoria) == a.id
        Text(a.nombre)
            .font(Diseno.letra(16, .semibold))
            .foregroundStyle(Diseno.tinta)
            .fixedSize(horizontal: false, vertical: true)
        Group {
            if puesto {
                Text("Lo llevas puesto.")
            } else if tiene {
                Text("Es tuyo. Póntelo cuando quieras.")
            } else if let nivel = a.premioDeNivel {
                Text("No se compra: te lo regala \(Elenco.nivel(nivel).nombre) la primera vez que le ganas.")
            } else if perfil.puntos >= a.precio {
                HStack(spacing: 5) { Text("Cuesta"); Puntaje(puntos: a.precio, tamano: 12.5); Text("y te alcanza.") }
            } else {
                HStack(spacing: 5) { Text("Cuesta"); Puntaje(puntos: a.precio, tamano: 12.5); Text("Te faltan \(a.precio - perfil.puntos).") }
            }
        }
        .font(Diseno.letra(12.5))
        .foregroundStyle(Diseno.gris)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 4)

        HStack(spacing: 8) {
            if puesto {
                // Quitárselo también lo suelta: si siguiera en prueba, el espejo lo mostraría igual y parecería
                // que no se pudo quitar. Por lo mismo, con algo puesto no se ofrece "Dejar de probar".
                Button("Quitármelo") {
                    modelo.alternar(a)
                    probando = nil
                }
                .buttonStyle(EstiloBoton())
                .marcado("Quitármelo")
            } else {
                Button("Dejar de probar") { probando = nil }
                    .buttonStyle(EstiloBoton())
                    .marcado("Dejar de probar")
                if tiene {
                    Button("Ponérmelo") { modelo.alternar(a) }
                        .buttonStyle(EstiloBoton())
                        .marcado("Ponérmelo")
                } else if a.premioDeNivel == nil {
                    Button("Comprar") { modelo.comprar(a) }
                        .buttonStyle(EstiloBoton(principal: perfil.puedeComprar(a)))
                        .disabled(!perfil.puedeComprar(a))
                        .marcado("Comprar")
                }
            }
        }
        .padding(.top, 12)
    }
}

/// Una opción con un primer plano adentro: una cara o un peinado. Es una sola ficha de color, recortada con su forma;
/// la elegida lleva el marco de tinta sobre su propio borde, así el dibujo nunca se sale del marco ni lo cruza.
private struct Muestra<Contenido: View>: View {
    let elegida: Bool
    let lado: CGFloat
    let fondo: UInt32
    var radio: CGFloat = 9
    let accion: () -> Void
    @ViewBuilder let contenido: () -> Contenido
    @State private var encima = false

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        Button(action: accion) {
            contenido()
                .frame(width: lado, height: lado)
                .background(Diseno.color(fondo))
                .clipShape(forma)
                .overlay(forma.strokeBorder(elegida ? Diseno.tinta : (encima ? Diseno.gris2 : Color.clear), lineWidth: Diseno.filoElegido))
                .contentShape(forma)
        }
        .buttonStyle(.plain)
        .onHover { encima = $0 }
        .accessibilityAddTraits(elegida ? .isSelected : [])
    }
}

/// Un artículo de la tienda.
private struct CeldaArticulo<Contenido: View>: View {
    let elegida: Bool
    let accion: () -> Void
    @ViewBuilder let contenido: () -> Contenido
    @State private var encima = false

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 11, style: .continuous)
        Button(action: accion) {
            contenido()
                .padding(.horizontal, 5)
                .padding(.top, 4)
                .padding(.bottom, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(forma.fill(encima && !elegida ? Diseno.hover : Color.white))
                .overlay(forma.strokeBorder(elegida ? Diseno.tinta : Diseno.linea, lineWidth: elegida ? Diseno.filoElegido : Diseno.filo))
                .contentShape(forma)
        }
        .buttonStyle(.plain)
        .onHover { encima = $0 }
        .accessibilityAddTraits(elegida ? .isSelected : [])
    }
}
