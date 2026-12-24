# Siege

Ajedrez para el Mac, pensado para quien recién empieza.
Creas tu personaje y te enfrentas, uno por uno, a los ocho rivales que defienden un castillo: del paje que recién aprende al gran maestro. Cada rival tiene su cara, su carácter, sus frases y tres retos que enseñan algo del juego. Jugando ganas puntos y estrellas: con los puntos vistes a tu personaje y con las estrellas subes de rango.
Su frase: "Ajedrez contra un rival a tu medida."

El nombre significa "asedio" en inglés: en el ajedrez se gana cercando al rey hasta dejarlo sin salida.

**Hecho con Claude.** El diseño, el código, las piezas y las pruebas los hizo Claude (Anthropic) en Claude Code, a partir de pedidos en lenguaje corriente. No es un producto de Anthropic ni cuenta con su respaldo.

**Autoría.** Dirección del software: Luis Lastra. Desarrollo: Claude (Anthropic).

**El rival es Stockfish.** Las jugadas del rival las calcula [Stockfish](https://stockfishchess.org), el motor de ajedrez de código abierto más fuerte que existe. Va dentro de la app como un programa aparte y tiene su propia licencia (ver "El motor y su licencia").

## Qué trae

- Un tablero con piezas dibujadas por código, en el estilo de la suite (Seer, Scour, Soothe): blanco, tinta y grises, con un solo rojo.
- Dos formas de mover: tocar la pieza y después la casilla, o arrastrarla. Al elegir una pieza se ve a dónde puede ir.
- Todas las reglas: enroque, captura al paso, coronación con elección de pieza, jaque, mate, y las tablas por rey ahogado, por repetir tres veces la posición, por 50 jugadas sin capturas ni peones y por falta de material.
- Un personaje propio: cara, peinado, piel, ojos, pelo y polera, gratis y cuando se quiera. La primera vez se arma en una pantalla solo para eso, con las opciones en grande y sin tienda; la tienda aparece después, al tocar tu retrato en el castillo.
- Ocho rivales con retrato, del que recién aprende a un aficionado firme. Se abren de a uno: para llegar al siguiente hay que vencer al anterior.
- Tres retos por rival, 24 en total, que enseñan lo que ese rival representa: abrir al centro, sacar las piezas, enrocar, no regalar nada. Cada reto logrado deja una estrella, y las estrellas suben el rango de quien juega, de Aprendiz a Leyenda.
- La muralla del castillo, con una torre por rival y un estandarte en cada una: gris si sigue cerrada, rojo y ondeando la del rival que espera, y del color de quien juega cuando ya lo venció.
- Caras que reaccionan a la partida: quien juega se preocupa si le pueden capturar una pieza, se asusta con un jaque y festeja el mate; el rival piensa, se enoja cuando pierde la dama y presume cuando va ganando. Los dos hablan en globos.
- Un reto del día, el mismo contra cualquier rival, que da 50 puntos y arma una racha si se cumple días seguidos.
- Un álbum de quince medallas: el primer jaque, la primera dama capturada, ganar con negras, diez partidas, los ocho rivales.
- Las piezas que cada uno lleva capturadas, junto a su personaje, con la ventaja de material.
- Un aviso rojo sobre la pieza propia que está por perderse.
- Puntos por capturar, dar jaque, enrocar, coronar y ganar. Al terminar la partida se ve la cuenta, con las tres estrellas del rival.
- Celebraciones cortas: los puntos de una jugada suben desde su casilla, una captura suelta chispas, la estrella de un reto salta cuando se logra y al ganar cae papel picado unos segundos.
- Sonidos de instrumentos de verdad (madera, marimba, vibráfono, celesta y arpa), apagados hasta que se enciendan en el menú.
- Un repaso de la partida terminada: las piezas se mueven de jugada en jugada, cada una con su etiqueta (genial, la mejor, buena, más o menos, error, error grave), globos sobre las piezas de las que se habla, que se tocan para saber por qué, flechas con lo que era mejor y con lo que quedó en peligro, una frase que lo explica y una gráfica de quién iba ganando.
- Una tienda para gastar los puntos en sombreros, lentes, capas, bigotes, tintes y trajes. Cada rival regala algo suyo la primera vez que pierde.
- Jugar con blancas o con negras.
- Un reloj de torneo, si se quiere, con los tres ritmos oficiales de la FIDE.
- Deshacer la última jugada, las veces que haga falta.
- Las jugadas se nombran en español (R rey, D dama, T torre, A alfil, C caballo): la última del rival, en el panel, y todas, en el repaso.
- Todo se guarda solo: el personaje, los puntos, lo comprado y la partida a medias.

## Cómo se usa

| Qué quieres | Cómo |
| --- | --- |
| Mover | Clic en tu pieza y clic en la casilla, o arrastra la pieza |
| Soltar la pieza elegida | Clic en ella otra vez, o en una casilla vacía |
| Coronar | Lleva el peón al final y elige la pieza en la tira que aparece; un clic fuera cancela |
| Elegir rival | En el castillo, clic en su tarjeta o en su torre, y "Jugar" |
| Saber por qué importa un reto | Durante la partida, clic en el reto: tu personaje lo explica. Otro clic lo calla |
| Encender o apagar los sonidos | Menú Partida, "Sonido" |
| Elegir color | El botón de las dos flechas, en el reloj del castillo |
| Elegir reloj | Clic en el reloj del castillo, o en el renglón que va debajo |
| Volver atrás | "Deshacer" o Cmd Z: quita tu última jugada y la respuesta del rival |
| Empezar otra contra el mismo rival | Cmd N; si hay una en curso, pregunta antes |
| Volver al castillo | "Castillo" o Cmd 1: la partida queda guardada y se puede seguir |
| Repasar la partida terminada | "Repasar la partida", en el resumen del final, o Cmd R |
| Ver las medallas y la racha | El botón "Medallas" arriba en el castillo; "Castillo" vuelve |
| Recorrer el repaso | Las flechas del panel o las del teclado, un clic en la gráfica, o el botón "Momento clave 2 de 3" |
| Saber por qué | Un clic en cualquier letrero del tablero del repaso ("Mejor aquí", "En peligro"); otro clic, o Esc, lo cierra |
| Cerrar el repaso | La equis del panel o Esc: vuelve el resumen |
| Cambiar el personaje o comprar | Clic en tu retrato, en el castillo, o Cmd 2 |

Las marcas del tablero son casillas pintadas, sin líneas encima de las piezas. En amarillo claro, de dónde salió y a dónde llegó la última jugada; en amarillo vivo, la pieza que elegiste. Un punto gris dice a dónde puede ir, y cuatro esquinas grises, qué pieza puede capturar. Si el punto o las esquinas son rojos, en esa casilla el rival se llevaría la pieza saliendo ganando: no es una jugada prohibida, es un aviso para mirar antes de mover. El disco rojo debajo de un rey avisa que está en jaque. El círculo rojo con un signo de exclamación marca una pieza tuya que el rival puede capturar saliendo ganando.

## El castillo

| Rival | Quién es | Cómo juega | Qué regala al perder |
| --- | --- | --- | --- |
| 1 | Pipo, el paje | Recién aprende. Regala piezas sin darse cuenta. | Su olla |
| 2 | Trasto, el bufón | Juega por jugar. Se distrae seguido. | Su gorro |
| 3 | Brida, la jinete | Ya sabe mover. Todavía se le escapan piezas. | Su casco |
| 4 | Fray Sesgo, el alfil | Mira una jugada más allá. A veces se descuida. | Su mitra |
| 5 | Doña Almena, la torre | Juega seguido. Casi no regala piezas. | Su armadura |
| 6 | Dama Brava, la reina | Aficionada. Aprovecha tus descuidos. | Su tiara |
| 7 | Rey Roque, el rey | Aficionado firme. Cuesta sacarle ventaja. | Su corona |
| 8 | Maestro Paltosky, el gran maestro | El jefe final del castillo. Hay que jugar atento. | Su monóculo y su chaleco |

El jefe final, Maestro Paltosky, es un panda de peluche con capucha de palta y chaleco azul tejido, y habla como alguien que ha pasado muchos videojuegos ("Ni siquiera Doom Slayer se atrevió a tanto").

Cada rival es uno de los ocho niveles de más abajo. Se abren de a uno, venciendo al anterior: no hay atajo para saltarse rivales.

Arriba del castillo va la muralla: ocho torres, de la más baja a la del jefe final, cada una con su estandarte. Un clic en una torre elige a su rival.

### Los retos y las estrellas

Cada rival trae tres retos, que se ven en el castillo y en el panel durante la partida. Un reto logrado deja una estrella y 40 puntos, una sola vez. La estrella se guarda aunque la partida se pierda o se deje a medias: lo que se aprendió, se aprendió.

| Rival | Reto 1 | Reto 2 | Reto 3 |
| --- | --- | --- | --- |
| Pipo | Abre con un peón del centro | Saca un caballo y un alfil | Dale jaque a Pipo |
| Trasto | Captura una pieza sin defensa | Da jaque con un peón | No pierdas tu dama |
| Brida | Saca tus dos caballos en 8 jugadas | Captura con un caballo | Da jaque con un caballo |
| Fray Sesgo | Saca tus dos alfiles en 10 jugadas | Captura con un alfil | Termina sin regalar piezas |
| Doña Almena | Enroca en tus primeras 10 jugadas | Lleva una torre a una columna abierta | Captura con una torre |
| Dama Brava | No saques tu dama en 6 jugadas | Captura su dama | Gánale sin perder tu dama |
| Rey Roque | Que te dé menos de 3 jaques | Corona un peón | Gánale con tu rey enrocado |
| Maestro Paltosky | Saca 4 piezas y enroca en 12 jugadas | Gánale sin deshacer jugadas | Dale jaque mate al jefe final |

Ningún reto premia la cantidad (capturar mucho, dar muchos jaques): premian hacer bien una cosa. Los de cuidar algo (no perder la dama, no regalar piezas, recibir pocos jaques) se deciden al terminar la partida, y si se pierde, cuentan solo cuando duró al menos 10 jugadas propias: perder enseguida no es haber cuidado nada.

Las estrellas suben el rango, que se lee bajo el nombre en el castillo:

| Rango | Estrellas |
| --- | --- |
| Aprendiz | 0 |
| Centinela | 3 |
| Estratega | 7 |
| Valiente | 12 |
| Prodigio | 18 |
| Leyenda | 24 |

Qué está medido y qué no:

- **Medido:** que cada reto se decide como dice (pruebas del núcleo, con partidas escritas a mano para lograrlo, fallarlo y dejarlo pendiente) y que las estrellas se guardan con el perfil.
- **No medido:** que los retos tengan la dificultad justa. Se escribieron pensando en lo que cada rival representa, no mirando a un niño jugar; puede que alguno salga solo y que otro cueste demasiado.

### El reto del día y la racha

Cada día toca un reto corto, igual contra cualquier rival: "Captura con un caballo", "Da jaque con una torre", "Termina sin regalar piezas". Hay veinte y salen en un orden fijo que salta de a siete por la lista, así que dos días seguidos nunca piden lo mismo y en veinte días pasan todos. Se ve en el castillo, debajo del nombre, y en el panel de la partida, debajo de los retos del rival; tocarlo hace que el personaje diga la pista.

Se cumple en cualquier partida del día, se gane o se pierda: da 50 puntos una sola vez por día. Cumplirlo días seguidos arma una racha; si pasa un día entero sin cumplirlo, la racha vuelve a cero. Como las estrellas, un reto del día logrado en una partida que se deja a medias se guarda igual. El día cambia a medianoche, en la hora del Mac.

### Las medallas

El botón "Medallas" del castillo abre el álbum: quince medallas, cada una se gana una sola vez y queda para siempre. Las que faltan se ven en blanco y gris, con lo que hay que hacer para ganarlas.

| Medallas | Cómo se ganan |
|---|---|
| Primera partida, Jaque mate, Diez partidas, Cinco victorias | Contando: partidas jugadas hasta el final y partidas ganadas |
| Primer jaque, Rey a salvo, Cazadama, Coronación | Al terminar una partida en que se dio jaque, se enrocó, se capturó la dama del rival o se coronó un peón, aunque se pierda |
| Con negras, Mano firme | Ganando con negras, o sin deshacer ninguna jugada |
| Tres días, Una semana | Con la racha del reto del día |
| Medio castillo, Castillo tomado, Las 24 estrellas | Con el avance en el castillo: cuatro rivales vencidos, los ocho, y todos los retos |

Las de contar no se guardan: se miran en el perfil cada vez, así que un perfil de antes ya trae las que le corresponden. Las nuevas se anuncian en el resumen del final de la partida.

### El reloj de torneo

En el castillo, entre tu personaje y el rival hay un reloj de ajedrez. Un clic en él abre un menú con el ritmo de la próxima partida, y el botón del medio cambia los colores. Parte en "Sin reloj". Con una partida a medias muestra el tiempo que quedaba, en pausa.

| Ritmo | Cómo es |
|---|---|
| Relámpago | 3 minutos, con 2 segundos por jugada: el del Mundial de relámpago |
| Rápido | 15 minutos, con 10 segundos por jugada: el del Mundial de ajedrez rápido |
| Clásico | 90 minutos para 40 jugadas y después 30 más, con 30 segundos por jugada: el de las Olimpiadas |

Los segundos por jugada valen desde la primera, así que el reloj parte con ellos ya sumados (15:10, no 15:00). Quien se queda sin tiempo pierde, salvo que al otro ya no le quede ninguna manera de dar mate: ahí son tablas (artículo 6.9 de las [Leyes del Ajedrez](https://handbook.fide.com/chapter/E012023); los ritmos rápido y relámpago son los del [reglamento del Mundial 2026](https://handbook.fide.com/files/handbook/wrbc_regulations_2026_open.pdf)). Ganar por tiempo es ganar: suma lo mismo y abre al rival que sigue, pero no cuenta como jaque mate para el reto del jefe final.

Con reloj no se deshacen jugadas. A diferencia de un torneo, el reloj queda en pausa en el castillo, en el personaje y con la app cerrada, y el tiempo de una partida a medias se guarda.

- **Límite conocido:** el rival contesta en menos de un segundo con cualquier ritmo, así que en la práctica su tiempo no se acaba.
- **Límite conocido:** "ninguna manera de dar mate" se decide por las piezas que quedan. Una posición trabada, donde nadie puede avanzar, cuenta como derrota.

### Los puntos

| Por | Puntos |
| --- | --- |
| Capturar un peón | 5 |
| Capturar un caballo o un alfil | 15 |
| Capturar una torre | 25 |
| Capturar la dama | 45 |
| Dar jaque | 5 |
| Enrocar | 10 |
| Coronar un peón | 20 |
| Dar jaque mate | 50 |
| Ganar | 40 + 20 por el número del rival |
| Ganarle a un rival por primera vez | 50 por el número del rival |
| Ganar sin deshacer | 30 |
| Lograr un reto por primera vez | 40 |
| Tablas | 20 + 5 por el número del rival |
| Perder (por jugar hasta el final) | 10 |

Los puntos de las jugadas se van viendo durante la partida y se cobran cuando termina. Si se deshace una jugada, sus puntos se van con ella; si se abandona la partida, sus puntos no se cobran, pero las estrellas ya logradas se guardan con los suyos.

### La tienda

| Sección | Se compra con puntos | Premio de un rival |
| --- | --- | --- |
| Sombreros | Gorra 80, capucha de palta 150, sombrero de mago 220, corona de oro 400 | Olla, gorro de bufón, casco, mitra, tiara, corona |
| Lentes | Redondos 60, de sol 120 | Monóculo |
| Capas | Roja 140, morada 140, de villano 260 | |
| Bigotes | Bigote 70, barba 130, bigote de villano 160 | |
| Tintes | Azul, rosado, verde, morado y blanco, 90 cada uno | |
| Trajes | Vestido de gala 180, traje de bufón 200, traje elegante 250, manto real 350 | Armadura, chaleco tejido |

Todo se puede probar antes de comprarlo. Se lleva una cosa por sección. Para quitarse algo se toca esa prenda y después "Quitármelo": el retrato grande queda sin ella. Otro toque en la prenda que se está probando la suelta.

## El repaso

Cuando la partida termina, Stockfish la mira entera a toda su fuerza mientras se lee el resumen. El botón "Repasar la partida" avisa cuánto lleva y se enciende cuando está listo. Una partida de 40 jugadas tarda entre 4 y 8 segundos (medido en el Mac donde se hizo, con 24 partidas de prueba: 52 milésimas de segundo por jugada de cada bando, en promedio; a ese ritmo, una de 90 jugadas serían cerca de 10 segundos). Si se empieza otra partida antes, el repaso se deja y el rival contesta sin esperar.

El tablero vuelve a cada jugada, con su insignia sobre la pieza, y la frase del panel la explica ("Podías capturar un caballo con Dxf2"). También se califican las jugadas del rival.

Al pasar de una jugada a otra, las piezas se deslizan a su casilla: la que se mueve va por encima y la capturada se desvanece cuando la otra llega. Hacia atrás, vuelven por el mismo camino. Si se salta a una jugada lejana (con un clic en la gráfica o con el botón de momentos clave), el salto se hace con calma: la posición se funde con la de justo antes de la jugada, se queda quieta tres cuartos de segundo para que se alcance a mirar, y recién entonces la jugada se hace, más despacio que de costumbre. Una vez hecha, aparecen en orden la insignia y los globos, de a uno, cada uno con su flecha.

Los globos van sobre las piezas de las que se habla, tres como máximo y uno por casilla:

| Globo | Qué señala | Ejemplos |
| --- | --- | --- |
| Blanco | Algo que pasó con la jugada | "Capturaste un caballo", "Jaque", "Rey protegido", "A salvo", "Queda en peligro", "Sale a jugar" |
| Blanco con borde rojo, y flecha roja | Lo que salió mal: la pieza que quedó regalada y quién la captura | "Sin defensa", "En peligro", "Das mate con esta" |
| Dorado, y flecha dorada | Lo que convenía jugar | "Mejor aquí", "Se podía capturar", "Mejor con esta", "Aquí era jaque mate" |

Cada globo busca su lugar: encima de su pieza si cabe, y si no debajo o al costado, sin montarse sobre otro globo ni tapar la insignia, las piezas de las que hablan los otros o el trazo de una flecha. Una jugada tranquila no lleva ninguno: en 24 partidas de prueba entre niveles del motor, cerca de la mitad de las jugadas salió sin globo, cuatro de cada diez con uno y poco más de una de cada diez con dos o tres (`herramientas/repaso.sh 3 1 1 14 --globos`).

| Etiqueta | Qué significa | Cómo se decide |
| --- | --- | --- |
| Genial | La mejor, y difícil de ver | Es la que prefiere el motor, la segunda opción era bastante peor (20 puntos menos de probabilidad de ganar) y no era de las que se ven solas: capturar algo que se regala, recapturar, salvar una pieza atacada o dar mate en una |
| La mejor | La misma que habría jugado el motor | Coincide con su primera opción, o da jaque mate |
| Buena | No era la mejor, pero no regala nada | Pierde menos de 8 puntos de probabilidad de ganar |
| Más o menos | Deja ir un poco de ventaja | Pierde entre 8 y 15 |
| Error | Deja ir bastante | Pierde entre 15 y 30, regala al menos un peón de diferencia que el rival cobra de inmediato, o deja pasar un mate en una |
| Error grave | Regala una pieza, la partida o un mate | Pierde 30 o más, o regala una torre o más |

La "probabilidad de ganar" sale de la cuenta del motor con una curva: un peón de ventaja pesa mucho en una posición pareja y casi nada cuando ya se tiene una dama de más. Por eso, quien va ganando por mucho puede jugar suelto sin que cada jugada salga marcada como error.

Cada globo se puede tocar, y lo dice con un signo de pregunta al final: sale un recuadro con su porqué, en una o dos frases. Todo lo que dice sale de mirar el tablero, no de adivinar lo que pensó el motor:

| Letrero | Qué explica su porqué |
|---|---|
| "Mejor aquí" y sus variantes | Lo que esa jugada hacía: dar mate, capturar algo (gratis, o con una pieza que vale menos), sacar del peligro una pieza o proteger otra, dar jaque, enrocar, coronar. Si no hacía nada de eso, lo que amenazaba para la jugada siguiente: un jaque mate (y si el mate aguantaba aunque el rival capturara lo que tenía a tiro) o una pieza atacada. Al principio de la partida, lo que enseña la apertura. Y al final, qué tuvo de malo la jugada que se hizo |
| "En peligro", "Sin defensa", "Sigue en peligro" | Qué pieza la captura, desde qué casilla, y por qué se sale perdiendo: nadie la defiende, o quien la ataca vale menos |
| Los de una jugada buena | La regla que hay detrás: por qué conviene el centro, qué es el enroque, las tres maneras de salir de un jaque, qué es un ahogado |

Si en el tablero no se ve ninguna razón, el porqué lo dice tal cual: el repaso lo hace un programa que mira muchas jugadas hacia adelante y ve una posición mejor, aunque todavía no se note.

Los "momentos clave" son las jugadas propias que vale la pena mirar: la mejor que se hizo y los dos errores que más costaron, sin repetir el mismo consejo. Son pocos a propósito. El panel dice en cuál se está ("Momento clave 1 de 3 · un error") y el botón, a cuál va. "Genial" sale poco: en 28 partidas de prueba, con el nivel 3 haciendo de persona contra Pipo, hubo una jugada genial en 4.

Qué está medido y qué no:

- **Medido:** que las cuentas salen como se describen (pruebas del núcleo, con casos escritos a mano) y que el repaso completo funciona con clics y teclas (ensayo de gestos).
- **Medido:** que los globos no se montan entre sí (3000 repartos al azar de tres globos, también en casillas vecinas y en los bordes) y que el tablero pasa por sus pasos en orden: la posición de antes, la jugada, la insignia y los globos de a uno (el ensayo anota cada paso).
- **No medido:** el ritmo. Una jugada tarda un tercio de segundo en hacerse y cada globo sale medio segundo después del anterior; son tiempos elegidos mirando cuadros sueltos, no probados con un niño delante.
- **Límite conocido:** los porqués miran una jugada hacia adelante, no más. Ven una amenaza de mate en una y una pieza que queda atacada; no ven una combinación de tres jugadas. Cuando la razón está más lejos, dicen que el programa mira más lejos, y nada más.
- **No medido:** que las etiquetas, las frases y los globos le sirvan a un niño. Los cortes (8, 15 y 30 puntos) se eligieron mirando partidas entre niveles del motor con `herramientas/repaso.sh`, no partidas de personas.
- **Límite conocido:** el motor mira 12 medias jugadas hacia adelante en cada posición. Alcanza para piezas regaladas y mates cortos; un plan largo puede quedar mal calificado.
- **Límite conocido:** una jugada que cae cerca de un corte puede salir de un lado o del otro. Dos repasos de las mismas 24 partidas, cambiando solo la memoria que se le da al motor, coincidieron en el 90 % de las etiquetas y en el 96 % si solo se mira bien, más o menos o mal. Dentro de la app la misma partida da siempre el mismo repaso: el motor parte limpio y usa un solo hilo.
- **Probado y descartado:** mirar 10 medias jugadas en vez de 12 tarda un tercio, pero coincide con el repaso de 12 solo en el 83 % de las etiquetas, menos que dos repasos de 12 entre sí. Usar más hilos no lo apura: a esta profundidad, con cuatro tarda lo mismo.

## Los sonidos

Son nueve toques cortos: mover, la jugada del rival, capturar, jaque, una estrella, ganar, perder, tablas y un premio de la tienda. Suena uno solo por jugada, el de lo más importante que pasó. Vienen apagados; se encienden en el menú Partida, con "Sonido", y la app lo recuerda.

No son grabaciones de alguien tocando ni tonos hechos por computador: las notas están escritas en `herramientas/sonidos/generar.py` y las toca FluidSynth con las muestras de instrumentos reales del banco MuseScore General (licencia MIT). Los créditos del banco y sus avisos de derechos van en `Recursos/Sonidos/CREDITOS.md`, que también viaja dentro de la app. Para volver a hacerlos:

```
brew install fluid-synth
herramientas/sonidos/generar.sh
```

Qué está medido y qué no: de cada sonido se revisó la forma (parte al instante, dura lo que dice, se apaga sin corte) y el espectro (se ven las notas escritas y nada más). **Cómo suenan no lo ha juzgado nadie todavía**: por eso vienen apagados.

Suenan con un motor de audio propio, en su propia cola, nunca en el hilo de la interfaz. Con el reproductor simple de macOS (`AVAudioPlayer`), cada sonido despertaba la salida de audio antes de volver y frenaba la ventana entre 30 y 480 milésimas: la pieza soltada se quedaba quieta ese rato. Ahora tocar un sonido le quita a la interfaz menos de una milésima (medido en silencio, con el volumen en cero). El motor queda encendido mientras se juega, cuesta medio por ciento de un núcleo, y se apaga solo tras dos minutos sin sonar.

## Los niveles

Cada rival del castillo juega con una de estas recetas. La escala es para quien recién empieza: los ocho se pueden vencer, y el último, aunque en el cuento sea un gran maestro, juega como un aficionado firme.

| Nivel | Rival | De dónde sale | Regala una pieza | Contra el nivel anterior |
| --- | --- | --- | --- | --- |
| 1 | Pipo | sorteo muy suelto entre 14 jugadas, mirando una sola jugada adelante | una cada 9 jugadas | (es el piso) |
| 2 | Trasto | sorteo entre 12 jugadas, menos suelto | una cada 10 a 14 | 88 % de los puntos en 40 partidas |
| 3 | Brida | el mismo, menos suelto | una cada 14 a 16 | 80 % en 40 partidas |
| 4 | Fray Sesgo | sorteo entre 10 jugadas, mirando dos adelante | una cada 19 a 20 | 88 % en 40 partidas |
| 5 | Doña Almena | el mismo, menos suelto | una cada 24 | 83 % en 40 partidas |
| 6 | Dama Brava | Stockfish limitado a Elo 1320, su mínimo | una cada 22 a 31 | 69 % en 60 partidas (dos tandas de 30: 80 % y 58 %) |
| 7 | Rey Roque | Stockfish limitado a Elo 1450 | una cada 25 a 36 | 70 % en 30 partidas |
| 8 | Maestro Paltosky | Stockfish limitado a Elo 1580 | una cada 40 | 62 % en 30 partidas |

Stockfish trae su propio límite de fuerza, pero no baja de Elo 1320, que ya le gana a quien juega poco. Por eso los niveles 1 a 5 se hacen de otra manera: el motor entrega sus mejores jugadas con la evaluación de cada una y Siege sortea entre ellas, dándole más peso a las buenas. Mientras más "suelto" el sorteo, más seguido elige una jugada mala. Con la receta de Pipo, por ejemplo, si le dejan una dama gratis la toma más o menos una vez de cada cuatro (cuenta hecha con la fórmula del sorteo, no medida).

Qué está medido y qué no:

- **Medido:** el orden. Cada nivel le ganó al anterior en partidas entre ellos (`herramientas/torneo.sh`, cifras de la tabla y de `herramientas/torneo-2026-12-15.txt`).
- **Medido con poco margen:** el último escalón. El 8 le ganó al 7 por 18 a 11 en 30 partidas; el orden se inclina a su favor, pero con tan pocas partidas no queda firme. Entre el 5 y el 6 pasó algo parecido: una tanda dio 80 % y la otra 58 %.
- **No medido:** cuánto le cuesta cada rival a una persona. Eso lo dirá quien juegue. El Elo de los niveles 6 a 8 es la escala del propio Stockfish, con poco tiempo para pensar; no equivale al Elo de una federación.

La primera escala llegaba hasta Stockfish completo (Elo 1700, 2200 y sin límite en los tres últimos niveles): para un principiante los tres eran inalcanzables, y sus premios también. Si se cambia la receta de un nivel en `Fuentes/Nucleo/Niveles.swift`, hay que volver a correr el torneo: en las pruebas de esta escala, una receta de sorteo pensada para ir debajo del Elo 1320 resultó ganarle.

## El motor y su licencia

Stockfish es software libre bajo la licencia GPL versión 3. Siege no lo modifica ni lo enlaza: lo arranca como un programa separado y conversa con él por texto (el protocolo UCI). El código de Siege tiene su propia licencia, más permisiva (archivo `LICENSE`).

- Para uso personal no hay nada más que hacer.
- **Si la app se publica o se le pasa a otra persona**, la GPL pide entregar con ella la licencia de Stockfish (ya va dentro de la app, en `Contents/Resources/Motor`) y ofrecer el código fuente de esa versión del motor, que está en https://github.com/official-stockfish/Stockfish. Conviene decirlo en la página de descarga.

El motor no está en este repositorio (pesa 100 MB). Se trae con:

```
brew install stockfish
herramientas/motor.sh
```

La versión que quedó se lee en `Recursos/Motor/VERSION.txt`.

## Descargar

La última versión está en [Releases](https://github.com/LastrarterotH/siege/releases/latest): se baja `Siege.zip`, se abre y se arrastra `Siege.app` a Aplicaciones. Es para Mac con chip de Apple (M1 o más nuevo) y macOS 14 o más nuevo.

Siege no está firmada con una cuenta de desarrollador de Apple, así que la primera vez macOS no la deja abrir con doble clic: hay que ir a Ajustes del Sistema, Privacidad y seguridad, y elegir "Abrir igualmente". Después abre normal.

## Actualizaciones

Una vez al día Siege le pregunta a GitHub cuál es la última versión publicada; no manda ningún dato de quien juega. Si hay una más nueva, avisa con "Actualizar y reiniciar" o "Después", y nunca en medio de una partida: espera a que se termine o se deje. Al actualizar, baja `Siege.zip` de este repositorio, comprueba que sea Siege, del número anunciado y con su firma intacta, la pone en lugar de la que está abierta y la vuelve a abrir. El personaje, los puntos y la partida a medias quedan como estaban.

En el menú Siege están "Buscar actualizaciones…", para preguntar en el momento, y "Buscar actualizaciones solo", para apagar la búsqueda diaria. `herramientas/probar-actualizacion.sh` prueba el reemplazo de punta a punta sin internet.

## Compilar e instalar

No usa Xcode ni dependencias: solo las Command Line Tools de Apple.

```
./build.sh            # compila, firma e instala en /Applications/Siege.app
./build.sh --local    # compila y deja la app en .build/ sin instalar
```

## Probar

```
./probar.sh
```

Corre las pruebas del núcleo: las reglas (contra las cifras publicadas de conteo de posiciones), la partida, la mesa (tocar, arrastrar, coronar, deshacer), los niveles, la conversación con el motor, las piezas en peligro, las caras, los puntos, el perfil, la tienda, lo que dicen los personajes, los retos con sus estrellas y el rango y el repaso (las etiquetas, las frases, los globos con sus porqués y dónde se pone cada uno, los momentos y la gráfica). Con Stockfish presente, además juega partidas al azar y compara, posición por posición, las jugadas legales de Siege con las de Stockfish.

La interfaz se revisa de dos maneras, sin permisos de captura ni de accesibilidad:

```
.build/Siege.app/Contents/MacOS/Siege --dibujar .build/muestras   # la ventana en cada momento, en PNG
.build/Siege.app/Contents/MacOS/Siege --gestos                    # una partida real: la app se manda clics y arrastres y juega contra el motor
.build/Siege.app/Contents/MacOS/Siege --repaso                    # la app de verdad con una partida de ejemplo recién terminada, para mirar el repaso sin jugar una entera; no guarda nada
SIEGE_ESCALA=1 .build/Siege.app/Contents/MacOS/Siege --dibujar .build/muestras-1x   # lo mismo, como se ve en un monitor que no es Retina
SIEGE_SOLO=repaso .build/Siege.app/Contents/MacOS/Siege --dibujar .build/muestras   # solo las del repaso
SIEGE_SOLO=globos .build/Siege.app/Contents/MacOS/Siege --dibujar .build/globos     # el tablero de cada jugada con globos de la partida de muestra, con blancas y con negras
SIEGE_CUADROS=.build/cuadros .build/Siege.app/Contents/MacOS/Siege --gestos         # además, los cuadros del tablero mientras hace una jugada del repaso, para mirar el movimiento
herramientas/costo.sh                                                               # cuánto procesador gasta lo que se mueve solo
```

Las muestras no arrancan el motor, salvo las del repaso: esas salen de una partida que Stockfish mira de verdad, y sin motor se saltan. Salen por defecto al doble de resolución (pantalla Retina). En un monitor corriente cada punto es un solo píxel y los retratos chicos se emborronan: por eso el dibujo de los personajes mide cuántos píxeles tiene y, cuando son pocos, engrosa los trazos finos y simplifica los ojos. Conviene mirar las dos versiones.

El ensayo de gestos también prueba lo que pasa al arrepentirse mientras el rival piensa (deshacer, cambiar de lado o empezar otra partida a mitad de su jugada) y recorre el juego completo: crear el personaje, ganar una partida, cobrar los puntos, recibir el premio, abrir al rival siguiente, comprar en la tienda y volver a abrir la app con todo guardado. Al final les hace clic a los botones del castillo, de la tienda, de la primera pantalla del personaje y del resumen: cada botón importante anota dónde quedó en la ventana (`marcado` en `VistaPersonajes.swift`) y el ensayo le apunta ahí. Y recorre el repaso: da un mate, espera a que el motor mire la partida, lo abre, pasa de jugada con los botones, con las flechas del teclado y con clics en la gráfica, lo cierra con Esc y con la equis, y empieza otra partida a mitad de un repaso para comprobar que el rival contesta sin esperarlo. Mientras lo recorre, el tablero anota cada paso que da: así se comprueba que la pieza va directo a su casilla, que al saltar se acomoda primero la posición de antes y que la insignia y los globos salen de a uno.

También recorre lo de los retos: las torres de la muralla eligen a su rival, un clic en un reto hace hablar al personaje, el mate deja su estrella y los puntos suben desde la casilla. Durante el ensayo nada suena: los sonidos se anotan en vez de tocarse, y así se comprueba que cada jugada pide uno solo y que con el interruptor apagado no se pide ninguno.

`herramientas/costo.sh` mide el procesador que gasta la app en una partida quieta, en el castillo, después de una jugada y durante el papel picado, en una ventana invisible. Medido en el Mac donde se hizo: una partida quieta y el castillo, menos del 2 % de un núcleo; el segundo que sigue a una captura, cerca de la mitad de un núcleo; los tres segundos del papel picado, casi un núcleo entero. El estandarte que ondea lo mueve el sistema, no la app: redibujarlo desde la app gastaba entre el 13 y el 30 % de un núcleo todo el tiempo que el castillo estuviera a la vista.

Y los niveles se miden con partidas entre ellos:

```
herramientas/torneo.sh             # cada nivel contra el siguiente
herramientas/torneo.sh 2 3 40      # una pareja, a 40 partidas
.build/torneo s:1:12:400 e:1320:100 24 1 --juez   # recetas sueltas, para probar un ajuste
```

El repaso se prueba sobre partidas entre niveles, para ver qué dice de una partida real:

```
herramientas/repaso.sh 4 1 1014               # el nivel 4 hace de persona contra Pipo: cuántas jugadas de cada tipo y qué momentos elige
herramientas/repaso.sh 4 1 1014 1 --detalle   # la misma, jugada por jugada, con lo que vio el motor
herramientas/repaso.sh 3 1 1 100              # cien partidas seguidas
herramientas/repaso.sh 3 1 1 14 --globos      # cuántas veces sale cada globo y cuántas jugadas llevan ninguno, uno, dos o tres
```

## Cómo está hecho

| Carpeta | Qué hay |
| --- | --- |
| `Fuentes/Nucleo` | Todo lo que no es interfaz: reglas (`Ajedrez`), partida, mesa de juego, niveles, la conversación con el motor, la geometría del tablero, los textos y el dibujo de las piezas y del ícono |
| `Fuentes/Nucleo`, el juego | Los rivales y sus frases (`Elenco`), el dibujo de los personajes (`DibujoPersonajes`), las caras (`Gesto`, `Animo`), las piezas en peligro (`Amenazas`), lo que se dice en cada momento (`Dialogo`), los puntos (`Puntos`), los retos, las estrellas y el rango (`Retos`), lo ganado y comprado (`Perfil`), la tienda (`Tienda`) y el repaso de la partida (`Repaso`: las etiquetas, las frases y los momentos) |
| `Fuentes/App` | La ventana: castillo con su muralla (`VistaMuralla`), tablero, panel, resumen de la partida, celebraciones (`VistaFestejos`), repaso (`VistaRepaso`), vestidor con tienda, bienvenida, los sonidos (`Sonidos`) y el modelo que une todo con el motor |
| `Pruebas` | Las pruebas del núcleo, con un arnés propio |
| `herramientas` | El ícono, la hoja de personajes, el torneo entre niveles, el repaso de partidas de muestra, el script que trae el motor, el que hace los sonidos y el que mide el gasto de lo que se mueve |
| `Recursos/Motor` | Stockfish, su licencia y sus autores |
| `Recursos/Sonidos` | Los nueve sonidos y los créditos del banco de instrumentos |

El nombre, la versión y el identificador de la app viven en `Fuentes/Nucleo/Marca.swift`.

Los personajes están dibujados por código, sin imágenes: una cara se arma con sus partes (rostro, peinado, nariz, ropa, sombrero, lentes) y cambia de gesto con la partida. Por eso cualquier prenda de la tienda le queda a cualquier personaje. Para agregar un rival o un artículo basta una entrada en `Elenco.swift` o en `Tienda.swift`; para cambiar un reto, una en `Retos.swift`. El jefe final es el único que no es una persona: su cabeza de panda es un rostro más (`Rostro.panda`), con su propia cara, que no se ofrece al crear el personaje.

## Lo que no hace todavía

- Sugerir jugadas durante la partida: el repaso llega cuando termina. El aviso rojo dice qué pieza está en peligro, no qué hacer.
- Explicar planes: las frases del repaso hablan de lo que se ve en el tablero (una pieza regalada, una captura que se dejó pasar, un mate), no de estrategia.
- Guardar el repaso: se arma al terminar la partida y se pierde al empezar otra o al cerrar la app.
- Guardar o cargar partidas en archivo.
- La lista de jugadas a la vista durante la partida: su lugar en el panel lo ocupan los retos. Las jugadas se recorren en el repaso.
- Música o sonido de ambiente: solo los toques cortos de cada jugada.
- Más de un jugador: hay un solo personaje por Mac.
- Un rival fuerte de verdad: la escala termina en un aficionado firme. Stockfish completo sigue ahí (receta `p:<ms>` en el torneo), pero ningún rival lo usa.
