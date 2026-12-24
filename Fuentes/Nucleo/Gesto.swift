/// Lo que siente un personaje en un momento de la partida. De esto sale su cara.
enum Gesto: String, CaseIterable, Codable {
    case tranquilo, pensando, contento, preocupado, asustado, triste, festejando, enojado, confiado
}
