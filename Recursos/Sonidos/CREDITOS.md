# Sonidos de Siege

Los sonidos de Siege no son grabaciones de alguien tocando: las notas están escritas en `herramientas/sonidos/generar.py` y las toca un programa, FluidSynth, con las muestras de instrumentos reales de un banco de sonidos que otras personas hicieron y publicaron. Gracias a cada una.

| Instrumentos | Banco de sonidos | Quiénes lo hicieron | Licencia | Dónde está |
| --- | --- | --- | --- | --- |
| Celesta, vibráfono, marimba, arpa y bloque de madera (programas 8, 11, 12, 46 y 115 del banco 0) | MuseScore General (`MuseScore_General.sf2`, versión 0.2) | Frank Wen (FluidR3, el banco original), Michael Cowgill (FluidR3Mono, la versión en un canal) y S. Christian Collins (la adaptación para MuseScore) | MIT | https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/ |

## Cuál es cuál

| Archivo | Cuándo suena | Qué es |
| --- | --- | --- |
| `mover.wav` | Al mover una pieza | Un golpe de bloque de madera |
| `mover-rival.wav` | Cuando mueve el rival | El mismo golpe, más grave y más bajo |
| `captura.wav` | Al capturar | La madera y dos notas de marimba que bajan |
| `jaque.wav` | Al dar o recibir jaque | Dos notas de vibráfono que suben |
| `estrella.wav` | Al lograr un reto | Cuatro notas de celesta que suben |
| `victoria.wav` | Al ganar | Una subida de marimba con arpa y el acorde arriba |
| `derrota.wav` | Al perder | Tres notas de vibráfono que bajan despacio |
| `tablas.wav` | Al empatar | La misma nota de vibráfono dos veces |
| `premio.wav` | Al comprar algo en la tienda | El arpa sube de corrido y la celesta la corona |

## Qué se hizo

- **Sala.** La reverberación de FluidSynth, como una sala chica. Sin coro.
- **Recorte.** Cada sonido parte dos milisegundos antes de su primera nota y termina fundido.
- **Volumen.** Cada uno se niveló a su pico: los de cada jugada suenan más bajo que los del final de la partida.
- **Formato.** 44,1 kHz, estéreo, 16 bits, sin comprimir.

La app trae los sonidos apagados: se encienden en el menú Partida, con "Sonido".

Todo el proceso está en `herramientas/sonidos/generar.sh`.

## Licencia del banco

El banco pide que estos avisos acompañen a todo lo que se haga con él. Van tal como vienen en su archivo de licencia (`MuseScore_General_License.md`):

```
FluidR3 (original version) by Frank Wen Copyright (c) 2000-02

Mono conversion (FluidR3Mono) by Michael Cowgill Copyright (c) 2014-17

Adaptation for MuseScore_General.sf2 by S. Christian Collins Copyright (c) 2018-19

Temple Blocks instrument provided by Ethan Winer Copyright (c) 2002

Drumline Cymbals provided by Michael Schorsch Copyright (c) 2016

MuseScore_General.sf2 is shared under the MIT license as described in COPYING, as was FluidR3Mono and FluidR3 before it.

The acknowledgements and copyright notices above must be included in any derivative work.


COPYING
---

Mono version:  Copyright (c) 2014-16 Michael Cowgill 
Copyright (c) 2000-2002, 2008 Frank Wen <getfrank@gmail.com>

Permission is hereby granted, free of charge, to any person
obtaining a copy of this software and associated documentation
files (the "Software"), to deal in the Software without
restriction, including without limitation the rights to use,
copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the
Software is furnished to do so, subject to the following
conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
OTHER DEALINGS IN THE SOFTWARE.
```
