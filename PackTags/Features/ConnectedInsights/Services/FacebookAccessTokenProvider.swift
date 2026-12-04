import FBSDKLoginKit
import ConnectedInsights

struct FacebookAccessTokenProvider: InstagramGraphAccessTokenProviding {
    var facebookToken: String? {
        guard let token = AccessToken.current, !token.isExpired else {
            return nil
        }
        return token.tokenString
    }
}
