import Foundation

// Las pruebas de Siege. Se corren con ./probar.sh
setvbuf(stdout, nil, _IOLBF, 0)
let inicioDePruebas = Date()
pruebasReglas()
pruebasPartida()
pruebasMesa()
pruebasNiveles()
pruebasVista()
pruebasJuego()
pruebasElenco()
pruebasRetos()
pruebasRepaso()
pruebasDiario()
pruebasVersiones()
pruebasReloj()
pruebasMotor()

let segundos = String(format: "%.1f", Date().timeIntervalSince(inicioDePruebas))
print("\n\(total - fallos) de \(total) pruebas pasaron en \(segundos) s.")
exit(fallos == 0 ? 0 : 1)
