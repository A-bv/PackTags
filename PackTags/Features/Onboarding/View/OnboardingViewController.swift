import UIKit

final class OnboardingViewController: UIViewController, UIScrollViewDelegate {

    // MARK: - UI

    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        return scrollView
    }()

    private let pageControl: UIPageControl = {
        let pageControl = UIPageControl()
        pageControl.pageIndicatorTintColor = UIColor(white: 0.667, alpha: 1)
        pageControl.currentPageIndicatorTintColor = .systemPurple
        pageControl.translatesAutoresizingMaskIntoConstraints = false
        return pageControl
    }()

    private let slidesRow: UIStackView = {
        let row = UIStackView()
        row.axis = .horizontal
        row.translatesAutoresizingMaskIntoConstraints = false
        return row
    }()

    private let getStartedBtn: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Get Started".localized(), for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    // MARK: - Content

    private let titles = [
        Strings.onBoardingPageTitle1,
        Strings.onBoardingPageTitle2,
        Strings.onBoardingPageTitle3
    ]

    private let captions = [
        Strings.onBoardingPageSubtitle1,
        Strings.onBoardingPageSubtitle2,
        Strings.onBoardingPageSubtitle3
    ]

    private let illustrations = [
        "intro1",
        "intro4",
        "intro5"
    ]

    // MARK: - Dependencies & callbacks

    private let viewModel: OnboardingViewModel

    // MARK: - Constants

    private enum Strings {
        static let onBoardingPageTitle1 = "WELCOME TO PACKTAGS".localized()
        static let onBoardingPageTitle2 = "UNIQUE PACKS".localized()
        static let onBoardingPageTitle3 = "ANALYTICS".localized()
        static let onBoardingPageSubtitle1 = "The smart notebook for your hashtags".localized()
        static let onBoardingPageSubtitle2 = "Automatically removes duplicates or invalid hashtags".localized()
        static let onBoardingPageSubtitle3 = "Tracks your results for the best strategy".localized()
    }

    private enum Constants {
        static let subtitleNumberOfLines = 3
        static let titleToSubtitleSpacing = CGFloat(10)
        static let illustrationToTitleSpacing = CGFloat(30)
        static let labelsHorizontalPadding = CGFloat(16)
        static let largestIllustrationSide = CGFloat(300)
        static let illustrationShareOfSlideWidth = CGFloat(0.8)
        static let illustrationShareOfSlideHeight = CGFloat(0.5)
        static let titleFontSize: CGFloat = 20
        static let subtitleFontSize: CGFloat = 18
        static let titleMaxFontSize: CGFloat = 28
        static let subtitleMaxFontSize: CGFloat = 24
    }

    // MARK: - Init

    init(viewModel: OnboardingViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .colorOnBoardBg

        setupViewHierarchy()
        setupConstraints()
        setupGetStartedButton()
        setupScrollView()
        setupSlides()
        initializePageControl()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed {
            viewModel.didDismiss()
        }
    }

    // MARK: - Setup

    private func setupViewHierarchy() {
        view.addSubview(scrollView)
        scrollView.addSubview(slidesRow)
        view.addSubview(pageControl)
        view.addSubview(getStartedBtn)
    }

    private func setupConstraints() {
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            scrollView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),

            slidesRow.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            slidesRow.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            slidesRow.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            slidesRow.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            slidesRow.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),

            pageControl.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 20),
            pageControl.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 32),
            pageControl.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -32),

            getStartedBtn.topAnchor.constraint(equalTo: pageControl.bottomAnchor, constant: 20),
            getStartedBtn.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 32),
            getStartedBtn.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -32),
            safeArea.bottomAnchor.constraint(equalTo: getStartedBtn.bottomAnchor, constant: 35)
        ])
    }

    private func setupSlides() {
        for index in titles.indices {
            let slide = makeSlide(index: index)
            slidesRow.addArrangedSubview(slide)
            slide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor).isActive = true
        }
    }

    private func setupGetStartedButton() {
        getStartedBtn.addTarget(self, action: #selector(didTap(_:)), for: .touchUpInside)
        getStartedBtn.isHidden = true
    }

    private func setupPageControlTarget() {
        pageControl.addTarget(self, action: #selector(pageChanged(_:)), for: .valueChanged)
    }

    private func initializePageControl() {
        pageControl.numberOfPages = titles.count
        pageControl.currentPage = 0
        setupPageControlTarget()
    }

    private func setupScrollView() {
        scrollView.delegate = self
        scrollView.isPagingEnabled = true
        scrollView.alwaysBounceVertical = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
    }

    private func makeIllustration(index: Int) -> UIImageView {
        let imageView = UIImageView(image: UIImage(named: illustrations[index]))
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }

    private func sizeIllustration(_ imageView: UIImageView, in slide: UIView) {
        let fitsTheWidth = imageView.widthAnchor.constraint(
            equalTo: slide.widthAnchor, multiplier: Constants.illustrationShareOfSlideWidth)
        fitsTheWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor),
            imageView.widthAnchor.constraint(lessThanOrEqualToConstant: Constants.largestIllustrationSide),
            imageView.heightAnchor.constraint(
                lessThanOrEqualTo: slide.heightAnchor, multiplier: Constants.illustrationShareOfSlideHeight),
            fitsTheWidth
        ])
    }

    private func makeLabel(text: String, font: UIFont, numberOfLines: Int) -> UILabel {
        let label = UILabel()
        label.textAlignment = .center
        label.numberOfLines = numberOfLines
        label.font = font
        label.adjustsFontForContentSizeCategory = true
        label.text = text
        return label
    }

    private func makeSlide(index: Int) -> UIView {
        let slide = UIView()
        let title = makeLabel(
            text: titles[index],
            font: UIFontMetrics(forTextStyle: .title2).scaledFont(
                for: UIFont.boldSystemFont(ofSize: Constants.titleFontSize),
                maximumPointSize: Constants.titleMaxFontSize),
            numberOfLines: 0)
        let subtitle = makeLabel(
            text: captions[index],
            font: UIFontMetrics(forTextStyle: .body).scaledFont(
                for: UIFont.systemFont(ofSize: Constants.subtitleFontSize),
                maximumPointSize: Constants.subtitleMaxFontSize),
            numberOfLines: Constants.subtitleNumberOfLines)

        let illustration = makeIllustration(index: index)
        let column = UIStackView(arrangedSubviews: [illustration, title, subtitle])
        column.axis = .vertical
        column.alignment = .center
        column.setCustomSpacing(Constants.illustrationToTitleSpacing, after: illustration)
        column.setCustomSpacing(Constants.titleToSubtitleSpacing, after: title)
        column.translatesAutoresizingMaskIntoConstraints = false
        slide.addSubview(column)
        NSLayoutConstraint.activate([
            column.centerYAnchor.constraint(equalTo: slide.centerYAnchor),
            column.leadingAnchor.constraint(equalTo: slide.leadingAnchor, constant: Constants.labelsHorizontalPadding),
            column.trailingAnchor.constraint(equalTo: slide.trailingAnchor, constant: -Constants.labelsHorizontalPadding),
            column.topAnchor.constraint(greaterThanOrEqualTo: slide.topAnchor),
            column.bottomAnchor.constraint(lessThanOrEqualTo: slide.bottomAnchor)
        ])
        sizeIllustration(illustration, in: slide)

        slide.isAccessibilityElement = true
        slide.accessibilityLabel = "\(titles[index]). \(captions[index])"
        return slide
    }
}

// MARK: - Scrolling & actions

extension OnboardingViewController {
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        setIndicatorForCurrentPage()
    }

    private func setIndicatorForCurrentPage() {
        let page = Int((scrollView.contentOffset.x / scrollView.bounds.width).rounded())
        pageControl.currentPage = page
        getStartedBtn.isHidden = page != titles.count - 1
    }

    @objc private func pageChanged(_ sender: Any) {
        let offset = CGPoint(x: scrollView.bounds.width * CGFloat(pageControl.currentPage), y: 0)
        scrollView.setContentOffset(offset, animated: true)
    }

    @objc private func didTap(_ sender: UIButton) {
        viewModel.markAsSeen()
        dismiss(animated: true)
    }
}
