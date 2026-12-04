import Foundation

struct FormulaPart: Identifiable, Equatable {
    enum Kind {
        case term
        case operation
    }

    let id: Int
    let text: String
    let kind: Kind

    private static let operationSymbols: Set<String> = ["+", "÷", "×"]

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
