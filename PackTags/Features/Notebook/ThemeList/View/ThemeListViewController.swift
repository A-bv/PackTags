import UIKit
import SwiftUI

final class ThemeListViewController: UIViewController {

    private enum Constants {
        static let horizontalMargin: CGFloat = 20
        static let columnSpacing: CGFloat = 16
        static let rowSpacing: CGFloat = 20
        static let gridTopMargin: CGFloat = 20
        static let gridBottomMargin: CGFloat = 24
    }

    private enum Strings {
        static let deleteConfirmation = "Delete this theme for good?".localized()
        static let yes = "Yes".localized()
        static let cancel = "Cancel".localized()
        static let delete = "Delete".localized()
        static let moveEarlier = "Move earlier".localized()
        static let moveLater = "Move later".localized()
    }

    private enum Item: Hashable {
        case theme(ThemeID)
        case newTheme
    }

    // MARK: - Dependencies

    private let viewModel: ThemeListViewModel

    // MARK: - Callbacks

    var onViewDidAppear: (() -> Void)?

    // MARK: - UI

    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()

    // MARK: - State

    private let thumbnails = ThemeThumbnailCache()

    // MARK: - Init

    init(viewModel: ThemeListViewModel) {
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
        let header = addHeader()
        addCollectionView(below: header)
        viewModel.onUpdate = { [weak self] in
            self?.thumbnails.removeAll()
            self?.applySnapshot()
        }
        viewModel.loadThemes()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        thumbnails.removeAll()
        applySnapshot()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guard navigationController?.topViewController !== self else { return }
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        onViewDidAppear?()
    }

    // MARK: - Setup

    private func addHeader() -> UIView {
        let headerView = ThemeListHeaderView(
            onSettings: { [weak self] in self?.viewModel.openSettings() },
            onSmartHashtags: { [weak self] in self?.viewModel.openSmartG() },
            onAnalytics: { [weak self] in self?.viewModel.openAnalytics() })
        let host = UIHostingController(rootView: headerView.packTagsStyle())
        host.sizingOptions = .intrinsicContentSize
        host.view.backgroundColor = .colorBkgd
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        return host.view
    }

    private func addCollectionView(below header: UIView) {
        collectionView.backgroundColor = .clear
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.delegate = self
        collectionView.dragDelegate = self
        collectionView.dropDelegate = self
        collectionView.dragInteractionEnabled = true
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: header.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { _, environment in
            let columns = ThemeListViewModel.columns(
                hasVeryLargeText: environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory)
            return Self.cardsSection(columns: columns, cardHeight: Self.cardHeight(columns: columns, in: environment))
        }
    }

    private static func cardHeight(columns: Int, in environment: any NSCollectionLayoutEnvironment) -> CGFloat {
        let container = environment.container.contentSize
        let columns = CGFloat(columns)
        let cardsWidth = container.width - 2 * Constants.horizontalMargin - (columns - 1) * Constants.columnSpacing
        return ThemeListViewModel.cardHeight(in: ThemeListViewModel.CardGrid(
            height: container.height,
            topMargin: Constants.gridTopMargin,
            rowSpacing: Constants.rowSpacing,
            columnWidth: cardsWidth / columns,
            captionHeight: ThemeCardView.captionHeight(compatibleWith: environment.traitCollection)))
    }

    private static func cardsSection(columns: Int, cardHeight: CGFloat) -> NSCollectionLayoutSection {
        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1 / CGFloat(columns)),
            heightDimension: .fractionalHeight(1))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .absolute(cardHeight))
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: groupSize,
            repeatingSubitem: item,
            count: columns)
        group.interItemSpacing = .fixed(Constants.columnSpacing)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = Constants.rowSpacing
        section.contentInsets = NSDirectionalEdgeInsets(
            top: Constants.gridTopMargin,
            leading: Constants.horizontalMargin,
            bottom: Constants.gridBottomMargin,
            trailing: Constants.horizontalMargin)
        return section
    }

    // MARK: - Cards

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Int, Item> {
        let themeCard = UICollectionView.CellRegistration<UICollectionViewCell, ThemeID> { [weak self] cell, _, id in
            guard let self, let row = self.viewModel.themeRow(withID: id) else { return }
            let card = ThemeCardView(
                name: row.name ?? "",
                detail: row.hashtagCountText,
                thumbnail: self.decodedThumbnail(for: row),
                actions: self.actions(for: id))
            cell.contentConfiguration = UIHostingConfiguration { card.packTagsStyle() }.margins(.all, 0)
        }
        let newThemeCard = UICollectionView.CellRegistration<UICollectionViewCell, Item> { cell, _, _ in
            cell.contentConfiguration = UIHostingConfiguration { NewThemeCardView().packTagsStyle() }.margins(.all, 0)
        }
        let dataSource = UICollectionViewDiffableDataSource<Int, Item>(collectionView: collectionView) { collectionView, indexPath, item in
            switch item {
            case .theme(let id):
                return collectionView.dequeueConfiguredReusableCell(using: themeCard, for: indexPath, item: id)
            case .newTheme:
                return collectionView.dequeueConfiguredReusableCell(using: newThemeCard, for: indexPath, item: item)
            }
        }
        dataSource.reorderingHandlers.canReorderItem = { item in
            if case .theme = item { return true }
            return false
        }
        dataSource.reorderingHandlers.didReorder = { [weak self] transaction in
            let orderedIDs = transaction.finalSnapshot.itemIdentifiers.compactMap { item -> ThemeID? in
                if case .theme(let id) = item { return id }
                return nil
            }
            guard let self, self.applyOrder(orderedIDs) else { return }
            self.refreshCards()
        }
        return dataSource
    }

    private func applyOrder(_ orderedIDs: [ThemeID]) -> Bool {
        do {
            try viewModel.applyOrder(orderedIDs)
            return true
        } catch {
            applySnapshot()
            AlertPresenter.showSaveError(from: self)
            return false
        }
    }

    private func moveTheme(_ id: ThemeID, _ move: ThemeListViewModel.Move) {
        guard applyOrder(viewModel.order(moving: id, move)) else { return }
        applySnapshot(animated: !UIAccessibility.isReduceMotionEnabled)
        if let position = viewModel.spokenPosition(of: id) { VoiceOver.announce(position) }
    }

    private func applySnapshot(animated: Bool = false) {
        refreshCards()
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems(viewModel.themeIDs.map(Item.theme) + [.newTheme])
        dataSource.apply(snapshot, animatingDifferences: animated)
    }

    private func refreshCards() {
        var snapshot = dataSource.snapshot()
        snapshot.reconfigureItems(snapshot.itemIdentifiers)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func decodedThumbnail(for row: ThemeListViewModel.ThemeRow) -> UIImage? {
        let key = row.id.rawValue as NSURL
        if let cached = thumbnails.cachedThumbnail(for: key) { return cached }
        if let data = row.thumbnail { decodeThumbnailOffTheMainThread(data, key: key, id: row.id) }
        return nil
    }

    private func decodeThumbnailOffTheMainThread(_ data: Data, key: NSURL, id: ThemeID) {
        let thumbnails = thumbnails
        Task { [weak self] in
            guard await thumbnails.decodeAndStore(data, for: key) else { return }
            self?.reconfigureCard(id)
        }
    }

    private func reconfigureCard(_ id: ThemeID) {
        var snapshot = dataSource.snapshot()
        guard snapshot.itemIdentifiers.contains(.theme(id)) else { return }
        snapshot.reconfigureItems([.theme(id)])
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func themeID(at indexPath: IndexPath) -> ThemeID? {
        guard case .theme(let id) = dataSource.itemIdentifier(for: indexPath) else { return nil }
        return id
    }

    // MARK: - Actions of a theme

    func actions(for id: ThemeID) -> [ThemeAction] {
        viewModel.availableMoves(for: id).map { moveAction($0, of: id) } + [deleteAction(of: id)]
    }

    private func moveAction(_ move: ThemeListViewModel.Move, of id: ThemeID) -> ThemeAction {
        let (title, symbol) = switch move {
        case .earlier: (Strings.moveEarlier, "arrow.left")
        case .later: (Strings.moveLater, "arrow.right")
        }
        return ThemeAction(title: title, symbol: symbol) { [weak self] in self?.moveTheme(id, move) }
    }

    private func deleteAction(of id: ThemeID) -> ThemeAction {
        ThemeAction(title: Strings.delete, symbol: "trash") { [weak self] in self?.presentDeletionSafeAlert(for: id) }
    }

    // MARK: - Deleting

    private func deleteTheme(_ id: ThemeID) {
        guard let index = viewModel.themeIDs.firstIndex(of: id) else { return }
        do {
            try viewModel.deleteTheme(at: index)
            applySnapshot()
        } catch {
            AlertPresenter.showSaveError(from: self)
        }
    }

    private func presentDeletionSafeAlert(for id: ThemeID) {
        let deleteAction = UIAlertAction(title: Strings.yes, style: .default) { [weak self] _ in
            self?.deleteTheme(id)
        }
        let cancelAction = UIAlertAction(title: Strings.cancel, style: .cancel)
        AlertPresenter.show(
            from: self,
            title: Strings.deleteConfirmation,
            actions: [deleteAction, cancelAction],
            preferred: cancelAction)
    }
}

// MARK: - Selecting and the menu of a theme

extension ThemeListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard navigationController?.topViewController === self else { return }
        if let id = themeID(at: indexPath), let index = viewModel.themeIDs.firstIndex(of: id) {
            viewModel.selectTheme(at: index)
        } else {
            viewModel.createTheme()
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemsAt indexPaths: [IndexPath],
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard let indexPath = indexPaths.first, let id = themeID(at: indexPath) else { return nil }
        return UIContextMenuConfiguration(actionProvider: { [weak self] _ in
            let actions = self?.actions(for: id) ?? []
            return UIMenu(children: actions.map { action in
                UIAction(title: action.title, image: UIImage(systemName: action.symbol)) { _ in action.perform() }
            })
        })
    }
}

// MARK: - Reordering by dragging

extension ThemeListViewController: UICollectionViewDragDelegate, UICollectionViewDropDelegate {
    func collectionView(
        _ collectionView: UICollectionView,
        itemsForBeginning session: UIDragSession,
        at indexPath: IndexPath
    ) -> [UIDragItem] {
        guard themeID(at: indexPath) != nil else { return [] }
        return [UIDragItem(itemProvider: NSItemProvider())]
    }

    func collectionView(
        _ collectionView: UICollectionView,
        dropSessionDidUpdate session: UIDropSession,
        withDestinationIndexPath destinationIndexPath: IndexPath?
    ) -> UICollectionViewDropProposal {
        guard session.localDragSession != nil,
              let destinationIndexPath,
              destinationIndexPath.item < viewModel.themeCount
        else { return UICollectionViewDropProposal(operation: .forbidden) }
        return UICollectionViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    func collectionView(_ collectionView: UICollectionView, performDropWith coordinator: UICollectionViewDropCoordinator) {}
}
