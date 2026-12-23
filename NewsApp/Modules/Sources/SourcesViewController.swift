import SnapKit
import UIKit

@MainActor
protocol SourcesViewProtocol: AnyObject {
    func render(state: SourcesPresenter.ViewState)
    func setLoadingMore(_ isLoadingMore: Bool)
}

final class SourcesViewController: UIViewController, SourcesViewProtocol {
    private enum Item: Hashable {
        case source(NewsSource)
        case initialSkeleton(Int)
        case pageSkeleton(Int)
    }

    private let presenter: SourcesPresenterProtocol

    private let searchController: UISearchController = {
        let controller = UISearchController(searchResultsController: nil)
        controller.obscuresBackgroundDuringPresentation = false
        controller.hidesNavigationBarDuringPresentation = false
        controller.searchBar.placeholder = "Search sources..."
        return controller
    }()

    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.backgroundColor = .systemBackground
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 76
        tableView.keyboardDismissMode = .onDrag
        return tableView
    }()

    private let emptyStateView = EmptyStateView()
    private let errorStateView = ErrorStateView()

    private var dataSource: UITableViewDiffableDataSource<Int, Item>!
    private var hasAppliedInitialSnapshot = false

    init(presenter: SourcesPresenterProtocol) {
        self.presenter = presenter
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupDataSource()
        presenter.viewDidLoad()
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.hidesBackButton = true

        configureBreadcrumbButton()

        searchController.searchResultsUpdater = self
        searchController.definesPresentationContext = true
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        navigationItem.preferredSearchBarPlacement = .stacked

        tableView.delegate = self

        view.addSubview(tableView)
        view.addSubview(emptyStateView)
        view.addSubview(errorStateView)

        tableView.isHidden = true
        emptyStateView.isHidden = true
        errorStateView.isHidden = true
        errorStateView.onRetry = { [weak self] in
            self?.presenter.retry()
        }
    }

    private func setupConstraints() {
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        emptyStateView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }

        errorStateView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
    }

    private func configureBreadcrumbButton() {
        let backImage = UIImage(
            systemName: "chevron.left",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        )
        let backButton = UIButton(type: .system)
        backButton.setImage(backImage, for: .normal)
        backButton.tintColor = .label
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.accessibilityLabel = "Back to Categories"
        backButton.widthAnchor.constraint(equalToConstant: 24).isActive = true
        backButton.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let titleLabel = UILabel()
        titleLabel.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: .systemFont(ofSize: 17, weight: .semibold)
        )
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .label
        titleLabel.text = presenter.categoryTitle
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        titleLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 240).isActive = true

        let stackView = UIStackView(arrangedSubviews: [backButton, titleLabel])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 4

        let breadcrumbItem = UIBarButtonItem(customView: stackView)
        if #available(iOS 26.0, *) {
            breadcrumbItem.hidesSharedBackground = true
            breadcrumbItem.sharesBackground = false
        }

        navigationItem.leftBarButtonItems = [breadcrumbItem]
    }

    private func setupDataSource() {
        tableView.register(SourceCell.self, forCellReuseIdentifier: SourceCell.reuseIdentifier)
        tableView.register(
            SourceSkeletonCell.self,
            forCellReuseIdentifier: SourceSkeletonCell.reuseIdentifier
        )

        dataSource = UITableViewDiffableDataSource<Int, Item>(tableView: tableView) { tableView, indexPath, item in
            switch item {
            case .source(let source):
                guard let cell = tableView.dequeueReusableCell(
                    withIdentifier: SourceCell.reuseIdentifier,
                    for: indexPath
                ) as? SourceCell else {
                    return UITableViewCell()
                }
                cell.configure(with: source)
                return cell
            case .initialSkeleton, .pageSkeleton:
                guard let cell = tableView.dequeueReusableCell(
                    withIdentifier: SourceSkeletonCell.reuseIdentifier,
                    for: indexPath
                ) as? SourceSkeletonCell else {
                    return UITableViewCell()
                }
                return cell
            }
        }
    }

    func render(state: SourcesPresenter.ViewState) {
        switch state {
        case .loading:
            errorStateView.isHidden = true
            emptyStateView.isHidden = true
            tableView.isHidden = false
            applyInitialSkeletonSnapshot()
        case .loaded:
            emptyStateView.isHidden = true
            errorStateView.isHidden = true
            tableView.isHidden = false
            applySnapshot(sources: presenter.sources)
        case .empty:
            errorStateView.isHidden = true
            tableView.isHidden = true
            emptyStateView.configure(
                title: "No Sources",
                message: "Try another search or category.",
                systemImage: "newspaper"
            )
            emptyStateView.isHidden = false
        case .error(let message):
            emptyStateView.isHidden = true
            tableView.isHidden = true
            errorStateView.configure(message: message)
            errorStateView.isHidden = false
        }
    }

    func setLoadingMore(_ isLoadingMore: Bool) {
        if isLoadingMore {
            appendPageSkeleton()
        } else {
            removePageSkeleton()
        }
    }

    private func applySnapshot(sources: [NewsSource]) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems(sources.map(Item.source), toSection: 0)
        dataSource.apply(snapshot, animatingDifferences: hasAppliedInitialSnapshot)
        hasAppliedInitialSnapshot = true
    }

    private func applyInitialSkeletonSnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems((0..<10).map(Item.initialSkeleton), toSection: 0)
        dataSource.apply(snapshot, animatingDifferences: false)
        hasAppliedInitialSnapshot = false
    }

    private func appendPageSkeleton() {
        var snapshot = dataSource.snapshot()
        guard !snapshot.itemIdentifiers.contains(where: { item in
            if case .pageSkeleton = item {
                return true
            }
            return false
        }) else {
            return
        }

        let skeletonItems = [Item.pageSkeleton(0), Item.pageSkeleton(1)]
        snapshot.appendItems(skeletonItems, toSection: 0)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func removePageSkeleton() {
        var snapshot = dataSource.snapshot()
        let skeletonItems = snapshot.itemIdentifiers.filter { item in
            if case .pageSkeleton = item {
                return true
            }
            return false
        }
        guard !skeletonItems.isEmpty else {
            return
        }
        snapshot.deleteItems(skeletonItems)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }
}

extension SourcesViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter.didSelectSource(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard indexPath.row == presenter.sources.count - 1 else {
            return
        }
        presenter.loadNextPage()
    }
}

extension SourcesViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        presenter.searchQueryChanged(searchController.searchBar.text ?? "")
    }
}
