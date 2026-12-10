struct FacebookToken {
    let tokenString: String?
    let diagnostic: String

    init(tokenString: String?, diagnostic: String = "") {
        self.tokenString = tokenString
        self.diagnostic = diagnostic
    }
}
