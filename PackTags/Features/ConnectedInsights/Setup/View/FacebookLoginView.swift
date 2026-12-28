import SwiftUI
import NeumorphicSwiftUI

struct FacebookLoginView: View {
    private enum Strings {
        static let trackingOn = "App tracking on".localized()
        static let trackingOff = "App tracking off".localized()
        static let trackingOffDetail = "Meta features need app tracking. Turn on Allow Tracking in Settings.".localized()
        static let manage = "Manage".localized()
        static let spokenManage = "App tracking setting".localized()
        static let spokenGuide = "spokenFacebookLoginGuide".localized()
        static let setupHelp = "Setup".localized()
        static let reset = "Reset Facebook Login".localized()
        static let wrongSetupTitle = "Edit Your Setup".localized()
        static let troubleshooting = "troubleShootingAlertMessage".localized()
        static let enableTracking = "Enable Tracking".localized()
        static let ok = "OK"
        static let connectedTitle = "Connected!".localized()
        static let connectedMessage = "You can now access analytics and generate hashtags.".localized()
        static let trackingInfoTitle = "Why tracking?".localized()
        static let trackingInfoMessage = "trackingInfoMessage".localized()
        static let close = "Close".localized()
        static let facebookLogin = "Facebook Login".localized()
        static let loading = "Loading...".localized()
    }

    private enum Constants {
        static let smallestTapTarget: CGFloat = 44
        static let trackingSpacing: CGFloat = 8
        static let sectionSpacing: CGFloat = 24
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    @State private var viewModel: FacebookLoginViewModel

    @State private var showWrongSetup = false
    @State private var showTrackingInfo = false
    @State private var showConnected = false

    init(viewModel: FacebookLoginViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VisualEffectBlurView().ignoresSafeArea()

                GeometryReader { screen in
                    ScrollView {
                        VStack(spacing: Constants.sectionSpacing) {
                            trackingRow
                            Spacer(minLength: 0)
                            if isVoiceOverOn {
                                spokenGuide
                            }
                            loginButton
                            Spacer(minLength: 0)
                            resetButton
                        }
                        .padding()
                        .frame(maxWidth: .infinity, minHeight: screen.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }

                if viewModel.isBusy {
                    ProgressView()
                        .scaleEffect(1.4)
                        .accessibilityLabel(Text(Strings.loading))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(Strings.setupHelp) { viewModel.showSetupInfo() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { viewModel.close() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(Text(Strings.close))
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .task {
                if viewModel.hasSeenSetupInfo { await viewModel.onAppear() }
            }
            .onChange(of: viewModel.result) { _, result in
                switch result {
                case .connected:
                    if viewModel.connectedViaLogin {
                        showConnected = true
                    } else {
                        viewModel.acknowledgeExistingConnection()
                    }
                case .sessionExpired, .failed:
                    showWrongSetup = true
                case .none:
                    break
                }
            }
            .alert(Strings.wrongSetupTitle, isPresented: $showWrongSetup) {
                if !viewModel.isTrackingAuthorized {
                    Button(Strings.enableTracking) {
                        viewModel.clearResult()
                        Task { await viewModel.handleTrackingTap() }
                    }
                }
                Button(Strings.ok, role: .cancel) { viewModel.clearResult() }
            } message: {
                Text(wrongSetupMessage)
            }
            .alert(Strings.trackingInfoTitle, isPresented: $showTrackingInfo) {
                Button(Strings.ok, role: .cancel) {}
            } message: {
                Text(Strings.trackingInfoMessage)
            }
            .alert(Strings.connectedTitle, isPresented: $showConnected) {
                Button(Strings.ok) { viewModel.confirmConnected() }
            } message: {
                Text(Strings.connectedMessage)
            }
        }
    }

    private var trackingRow: some View {
        VStack(alignment: .leading, spacing: Constants.trackingSpacing) {
            trackingLayout {
                trackingState
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                }
                trackingButtons
            }
            if !viewModel.isTrackingAuthorized {
                Text(Strings.trackingOffDetail)
                    .font(.footnote)
                    .foregroundStyle(Color.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }

    private var trackingLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.trackingSpacing))
            : AnyLayout(HStackLayout(spacing: Constants.trackingSpacing))
    }

    private var trackingState: some View {
        Label {
            Text(viewModel.isTrackingAuthorized ? Strings.trackingOn : Strings.trackingOff)
        } icon: {
            Image(systemName: viewModel.isTrackingAuthorized ? "checkmark.circle" : "exclamationmark.triangle.fill")
                .foregroundStyle(viewModel.isTrackingAuthorized ? Color.secondaryText : Color.orange)
                .accessibilityHidden(true)
        }
        .font(.footnote)
    }

    private var trackingButtons: some View {
        HStack(spacing: Constants.trackingSpacing) {
            Button { Task { await viewModel.handleTrackingTap() } } label: {
                Text(Strings.manage)
                    .font(.footnote)
                    .frame(minWidth: Constants.smallestTapTarget, minHeight: Constants.smallestTapTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text(isVoiceOverOn ? Strings.spokenManage : Strings.manage))
            Button { showTrackingInfo = true } label: {
                Image(systemName: "info.circle")
                    .frame(minWidth: Constants.smallestTapTarget, minHeight: Constants.smallestTapTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text(Strings.trackingInfoTitle))
        }
        .tint(.brandAccentForeground)
    }

    private var spokenGuide: some View {
        Text(Strings.spokenGuide)
            .font(.footnote)
            .foregroundStyle(Color.secondaryText)
            .padding(.horizontal)
    }

    private var loginButton: some View {
        Button {
            Task { await viewModel.logIn() }
        } label: {
            Text(Strings.facebookLogin)
                .font(.headline)
                .foregroundColor(.brandAccentForeground)
                .padding(.horizontal)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .disabled(viewModel.isBusy)
    }

    private var resetButton: some View {
        Button { viewModel.resetFacebookSession() } label: {
            Text(Strings.reset)
                .font(.footnote)
                .foregroundStyle(Color.brandAccentForeground)
                .frame(minHeight: Constants.smallestTapTarget)
                .contentShape(Rectangle())
        }
        .disabled(viewModel.isBusy)
    }

    private var wrongSetupMessage: String {
        if !viewModel.isTrackingAuthorized {
            return Strings.trackingOffDetail
        }
        if case let .failed(message?) = viewModel.result {
            return Strings.troubleshooting + "\n\n" + message
        }
        return Strings.troubleshooting
    }
}

#Preview {
    FacebookLoginView(viewModel: FacebookLoginViewModel(
        gateway: UnavailableConnectedInsightsGateway(),
        settings: UserDefaultsAppSettings(),
        navigation: FacebookLoginNavigation(close: {}, didConnect: {}, didFindExistingConnection: {}, showSetupInfo: {}),
        facebookSessionService: FacebookSessionService(),
        tracking: AppTrackingAuthorizer()))
}
