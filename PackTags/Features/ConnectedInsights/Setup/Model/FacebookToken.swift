import FBSDKLoginKit

struct FacebookToken {
    let tokenString: String?
    let diagnostic: String

    init(tokenString: String?, diagnostic: String = "") {
        self.tokenString = tokenString
        self.diagnostic = diagnostic
    }

    init() {
        guard let token = AccessToken.current else {
            tokenString = nil
            diagnostic = "AccessToken.current=nil"
            return
        }
        tokenString = token.tokenString
        diagnostic = "AccessToken.current=present, isExpired=\(token.isExpired), expirationDate=\(token.expirationDate)"
    }
}
