enum FacebookLoginOutcome {
    case loggedIn
    case cancelled
    case failed(Error)
}
