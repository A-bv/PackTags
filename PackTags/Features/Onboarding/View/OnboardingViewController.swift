import SwiftUI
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
        pageControl.pageIndicatorTintColor = .secondaryText.withAlphaComponent(0.7)
        pageControl.currentPageIndicatorTintColor = .brandAccentForeground
        pageControl.translatesAutoresizingMaskIntoConstraints = false
        return pageControl
    }()

    private let slidesRow: UIStackView = {
        let row = UIStackView()
        row.axis = .horizontal
        row.translatesAutoresizingMaskIntoConstraints = false
        return row
    }()

    private lazy var nextButton: UIView & UIContentView = {
        let button = nextButtonContent.makeContentView()
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private var illustrations: [UIView & UIContentView] = []
    private var slideColumns: [UIStackView] = []

    // MARK: - Dependencies & callbacks

    private let viewModel: OnboardingViewModel

    // MARK: - Constants

    private enum Constants {
        static let titleToSubtitleSpacing = CGFloat(10)
        static let illustrationToTitleSpacing = CGFloat(30)
        static let labelsHorizontalPadding = CGFloat(16)
        static let widestIllustration = CGFloat(340)
        static let illustrationShareOfSlideWidth = CGFloat(0.9)
        static let illustrationHeightShareOfItsWidth = CGFloat(0.8)
        static let illustrationShareOfSlideHeight = CGFloat(0.5)
        static let titleFontSize: CGFloat = 28
        static let subtitleFontSize: CGFloat = 17
        static let touchHeight: CGFloat = 44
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
        view.backgroundColor = .colorBkgd

        setupViewHierarchy()
        setupConstraints()
        setupScrollView()
        setupSlides()
        setupPageControl()
        readOnly(page: viewModel.currentPage)
        showIllustrationsUnlessTextIsVeryLarge()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (screen: OnboardingViewController, _) in
            screen.showIllustrationsUnlessTextIsVeryLarge()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        playThePicture(ofPage: viewModel.currentPage)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed {
            viewModel.didDismiss()
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        let pageBeforeTurning = viewModel.currentPage
        coordinator.animate { [weak self] _ in self?.stay(onPage: pageBeforeTurning) }
    }

    // MARK: - Setup

    private func setupViewHierarchy() {
        view.addSubview(scrollView)
        scrollView.addSubview(slidesRow)
        view.addSubview(pageControl)
        view.addSubview(nextButton)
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

            pageControl.topAnchor.constraint(equalTo: scrollView.bottomAnchor),
            pageControl.heightAnchor.constraint(equalToConstant: Constants.touchHeight),
            pageControl.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 32),
            pageControl.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -32),

            nextButton.topAnchor.constraint(equalTo: pageControl.bottomAnchor),
            nextButton.heightAnchor.constraint(greaterThanOrEqualToConstant: Constants.touchHeight),
            nextButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 32),
            nextButton.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -32),
            safeArea.bottomAnchor.constraint(equalTo: nextButton.bottomAnchor, constant: 25)
        ])
    }

    private func setupSlides() {
        for page in viewModel.pages {
            let slide = makeSlide(page)
            slidesRow.addArrangedSubview(slide)
            slide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor).isActive = true
        }
    }

    private var nextButtonContent: some UIContentConfiguration {
        UIHostingConfiguration {
            AccentPillButton(title: viewModel.buttonTitle) { [weak self] in self?.didTapNext() }
                .packTagsStyle()
        }
        .margins(.all, 0)
    }

    private func setupPageControl() {
        pageControl.numberOfPages = viewModel.pages.count
        pageControl.addTarget(self, action: #selector(didPickPage), for: .valueChanged)
    }

    private func readOnly(page: Int) {
        view.accessibilityElements = [slideColumns[page], pageControl, nextButton]
    }

    private func showIllustrationsUnlessTextIsVeryLarge() {
        let isTextVeryLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        illustrations.forEach { $0.isHidden = isTextVeryLarge }
    }

    private func setupScrollView() {
        scrollView.delegate = self
        scrollView.isPagingEnabled = true
        scrollView.alwaysBounceVertical = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
    }

    private func sizeIllustration(_ illustration: UIView, in slide: UIScrollView) {
        let fitsTheWidth = illustration.widthAnchor.constraint(
            equalTo: slide.frameLayoutGuide.widthAnchor, multiplier: Constants.illustrationShareOfSlideWidth)
        fitsTheWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            illustration.heightAnchor.constraint(
                equalTo: illustration.widthAnchor, multiplier: Constants.illustrationHeightShareOfItsWidth),
            illustration.widthAnchor.constraint(lessThanOrEqualToConstant: Constants.widestIllustration),
            illustration.heightAnchor.constraint(
                lessThanOrEqualTo: slide.frameLayoutGuide.heightAnchor, multiplier: Constants.illustrationShareOfSlideHeight),
            fitsTheWidth
        ])
    }

    private func makeLabel(text: String, font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = font
        label.textColor = color
        label.adjustsFontForContentSizeCategory = true
        label.text = text
        return label
    }

    private func makeSlide(_ page: OnboardingViewModel.Page) -> UIScrollView {
        let illustration = picture(of: page, isShown: false).makeContentView()
        illustrations.append(illustration)
        let title = makeLabel(
            text: page.title,
            font: .rounded(size: Constants.titleFontSize, weight: .bold, scalingLike: .title1),
            color: .titleText)
        let subtitle = makeLabel(
            text: page.caption,
            font: .rounded(size: Constants.subtitleFontSize, weight: .medium, scalingLike: .body),
            color: .secondaryText)

        let column = UIStackView(arrangedSubviews: [illustration, title, subtitle])
        column.axis = .vertical
        column.alignment = .center
        column.setCustomSpacing(Constants.illustrationToTitleSpacing, after: illustration)
        column.setCustomSpacing(Constants.titleToSubtitleSpacing, after: title)
        column.isAccessibilityElement = true
        column.accessibilityLabel = "\(page.title). \(page.caption)"
        slideColumns.append(column)

        let slide = UIScrollView()
        center(column, in: slide)
        sizeIllustration(illustration, in: slide)
        return slide
    }

    private func picture(of page: OnboardingViewModel.Page, isShown: Bool) -> some UIContentConfiguration {
        UIHostingConfiguration { OnboardingPicture(layers: page.pictureLayers, isShown: isShown) }
            .margins(.all, 0)
    }

    private func playThePicture(ofPage page: Int) {
        illustrations[page].configuration = picture(of: viewModel.pages[page], isShown: true)
    }

    private func center(_ column: UIView, in slide: UIScrollView) {
        let content = slide.contentLayoutGuide
        let screen = slide.frameLayoutGuide
        column.translatesAutoresizingMaskIntoConstraints = false
        slide.addSubview(column)
        NSLayoutConstraint.activate([
            content.widthAnchor.constraint(equalTo: screen.widthAnchor),
            content.heightAnchor.constraint(greaterThanOrEqualTo: screen.heightAnchor),
            column.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            column.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor),
            column.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: Constants.labelsHorizontalPadding),
            column.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -Constants.labelsHorizontalPadding)
        ])
    }
}

// MARK: - Scrolling & actions

extension OnboardingViewController {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView.bounds.width > 0 else { return }
        let page = Int((scrollView.contentOffset.x / scrollView.bounds.width).rounded())
        guard page != viewModel.currentPage, viewModel.pages.indices.contains(page) else { return }
        viewModel.currentPage = page
        pageControl.currentPage = page
        nextButton.configuration = nextButtonContent
        readOnly(page: page)
        playThePicture(ofPage: page)
    }

    private func offset(of page: Int) -> CGFloat {
        scrollView.bounds.width * CGFloat(page)
    }

    private func scroll(to page: Int) {
        let slides = !UIAccessibility.isReduceMotionEnabled
        scrollView.setContentOffset(CGPoint(x: offset(of: page), y: 0), animated: slides)
    }

    private func stay(onPage page: Int) {
        view.layoutIfNeeded()
        scrollView.contentOffset = CGPoint(x: offset(of: page), y: 0)
    }

    private var isBetweenPages: Bool {
        abs(scrollView.contentOffset.x - offset(of: viewModel.currentPage)) >= 1
    }

    @objc private func didPickPage() {
        scroll(to: pageControl.currentPage)
    }

    private func didTapNext() {
        guard !isBetweenPages else { return }
        guard let nextPage = viewModel.nextPage else {
            viewModel.markAsSeen()
            dismiss(animated: true)
            return
        }
        scroll(to: nextPage)
        readOnly(page: nextPage)
        UIAccessibility.post(notification: .layoutChanged, argument: slideColumns[nextPage])
    }
}
