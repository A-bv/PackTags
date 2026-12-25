enum HashtagParser {
    static func parse(_ text: String) -> [String] {
        text.matches(of: /(?!#\p{Hebrew}|#\p{Arabic})#\w+/).map { String($0.output) }
    }

    static func comparable(_ tag: String) -> String {
        tag.lowercased()
    }

    static func comparableTags(in text: String?) -> Set<String> {
        Set(parse(text ?? "").map(comparable))
    }
}
