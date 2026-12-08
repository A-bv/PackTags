import Foundation

struct FormulaPart: Identifiable, Equatable {
    enum Kind: Equatable {
        case term
        case operation
        case icon(systemImageName: String)
    }

    let id: Int
    let text: String
    let kind: Kind

    private static let operationSymbols: Set<String> = ["+", "÷", "×"]

    static func icons(adding terms: [(text: String, systemImageName: String)]) -> [FormulaPart] {
        terms
            .flatMap { [("+", Kind.operation), ($0.text, Kind.icon(systemImageName: $0.systemImageName))] }
            .dropFirst()
            .enumerated()
            .map { FormulaPart(id: $0.offset, text: $0.element.0, kind: $0.element.1) }
    }

    static func parts(of formula: String) -> [FormulaPart] {
        var texts: [(text: String, kind: Kind)] = []
        var termWords: [String] = []
        for word in formula.split(separator: " ").map(String.init) {
            guard operationSymbols.contains(word) else {
                termWords.append(word)
                continue
            }
            texts.append((termWords.joined(separator: " "), .term))
            texts.append((word, .operation))
            termWords = []
        }
        texts.append((termWords.joined(separator: " "), .term))
        return texts
            .filter { !$0.text.isEmpty }
            .enumerated()
            .map { FormulaPart(id: $0.offset, text: $0.element.text, kind: $0.element.kind) }
    }
}
