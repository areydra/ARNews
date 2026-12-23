import SnapKit
import UIKit

@MainActor
protocol ArticlesViewProtocol: AnyObject {
    func render(state: ArticlesPresenter.ViewState)
    func setLoadingMore(_ isLoadingMore: Bool)
}

final class ArticlesViewController: UIViewController, ArticlesViewProtocol {
    private enum Item: Hashable {
        case article(Article)
        case initialSkeleton(Int)
        case pageSkeleton(Int)
    }

    private let presenter: ArticlesPresenterProtocol

    private let searchController: UISearchController = {
        let controller = UISearchController(searchResultsController: nil)
        controller.obscuresBackgroundDuringPresentation = false
        controller.hidesNavigationBarDuringPresentation = false
        controller.searchBar.placeholder = "Search articles..."
        return controller
    }()

    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 132
        tableView.keyboardDismissMode = .onDrag
        return tableView
    }()

    private let refreshControl = UIRefreshControl()
    private let emptyStateView = EmptyStateView()
    private let errorStateView = ErrorStateView()

    private var dataSource: UITableViewDiffableDataSource<Int, Item>!

    init(presenter: ArticlesPresenterProtocol) {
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
        view.backgroundColor = .systemGroupedBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.hidesBackButton = true

        configureBreadcrumbItems()

        searchController.searchBar.delegate = self
        searchController.delegate = self
        searchController.definesPresentationContext = true
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        navigationItem.preferredSearchBarPlacement = .stacked

        refreshControl.addTarget(self, action: #selector(refreshTriggered), for: .valueChanged)
        tableView.refreshControl = refreshControl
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

    private func configureBreadcrumbItems() {
        let backImage = UIImage(
            systemName: "chevron.left",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        )
        let backButton = UIButton(type: .system)
        backButton.setImage(backImage, for: .normal)
        backButton.tintColor = .label
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.accessibilityLabel = "Back"
        backButton.widthAnchor.constraint(equalToConstant: 24).isActive = true
        backButton.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let parentButton = makeBreadcrumbButton(
            title: presenter.categoryTitle,
            action: #selector(parentTapped)
        )
        let slashLabel = makeBreadcrumbTextLabel(
            text: "/",
            weight: .regular,
            color: .tertiaryLabel
        )
        slashLabel.isAccessibilityElement = false
        let sourceLabel = makeBreadcrumbTextLabel(
            text: presenter.sourceTitle,
            weight: .semibold,
            color: .label
        )

        let stackView = UIStackView(arrangedSubviews: [
            backButton,
            parentButton,
            slashLabel,
            sourceLabel
        ])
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

    private func makeBreadcrumbButton(title: String, action: Selector) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.title = title
        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: 0,
            leading: 0,
            bottom: 0,
            trailing: 0
        )
        configuration.baseForegroundColor = .secondaryLabel
        configuration.titleLineBreakMode = .byTruncatingTail
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
                for: .systemFont(ofSize: 17, weight: .regular)
            )
            return outgoing
        }

        let button = UIButton(configuration: configuration)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.accessibilityLabel = "Back to \(title) sources"
        button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        button.widthAnchor.constraint(lessThanOrEqualToConstant: 140).isActive = true

        return button
    }

    private func makeBreadcrumbTextLabel(
        text: String,
        weight: UIFont.Weight,
        color: UIColor
    ) -> UILabel {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: .systemFont(ofSize: 17, weight: weight)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.text = text
        label.lineBreakMode = .byTruncatingTail
        label.numberOfLines = 1
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.widthAnchor.constraint(lessThanOrEqualToConstant: 150).isActive = true
        return label
    }

    private func setupDataSource() {
        tableView.register(ArticleCell.self, forCellReuseIdentifier: ArticleCell.reuseIdentifier)
        tableView.register(
            ArticleSkeletonCell.self,
            forCellReuseIdentifier: ArticleSkeletonCell.reuseIdentifier
        )

        dataSource = UITableViewDiffableDataSource<Int, Item>(tableView: tableView) { tableView, indexPath, item in
            switch item {
            case .article(let article):
                guard let cell = tableView.dequeueReusableCell(
                    withIdentifier: ArticleCell.reuseIdentifier,
                    for: indexPath
                ) as? ArticleCell else {
                    return UITableViewCell()
                }
                cell.configure(with: article)
                return cell
            case .initialSkeleton, .pageSkeleton:
                guard let cell = tableView.dequeueReusableCell(
                    withIdentifier: ArticleSkeletonCell.reuseIdentifier,
                    for: indexPath
                ) as? ArticleSkeletonCell else {
                    return UITableViewCell()
                }
                return cell
            }
        }
    }

    func render(state: ArticlesPresenter.ViewState) {
        refreshControl.endRefreshing()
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
            applySnapshot(articles: presenter.articles)
        case .empty:
            errorStateView.isHidden = true
            tableView.isHidden = true
            emptyStateView.configure(
                title: "No Articles",
                message: "Try another search or source.",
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

    private func applySnapshot(articles: [Article]) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        let items = articles.map(Item.article)
        snapshot.appendItems(items, toSection: 0)
        snapshot.reconfigureItems(items)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func applyInitialSkeletonSnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems((0..<6).map(Item.initialSkeleton), toSection: 0)
        dataSource.apply(snapshot, animatingDifferences: false)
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

    @objc private func parentTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func refreshTriggered() {
        presenter.refresh()
    }
}

extension ArticlesViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter.didSelectArticle(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard indexPath.row == presenter.articles.count - 1 else {
            return
        }
        presenter.loadNextPage()
    }
}

extension ArticlesViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        presenter.searchQuerySubmitted(searchBar.text ?? "")
        searchBar.resignFirstResponder()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchBar.resignFirstResponder()
        presenter.searchQuerySubmitted("")
    }
}

extension ArticlesViewController: UISearchControllerDelegate {
    func didDismissSearchController(_ searchController: UISearchController) {
        guard view.window != nil,
              navigationController?.topViewController === self else {
            return
        }
        presenter.searchQuerySubmitted("")
    }
}
