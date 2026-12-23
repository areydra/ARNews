import SnapKit
import UIKit

@MainActor
protocol CategoriesViewProtocol: AnyObject {
    func render(state: CategoriesPresenter.ViewState)
}

final class CategoriesViewController: UIViewController, CategoriesViewProtocol {
    private let presenter: CategoriesPresenterProtocol

    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 76
        return tableView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(
            for: .systemFont(ofSize: 34, weight: .bold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 0
        label.text = "Categories"
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.text = "Choose a topic to explore."
        return label
    }()

    private let headerStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .fill
        stackView.spacing = 8
        return stackView
    }()

    private let loadingView = LoadingView()
    private let emptyStateView = EmptyStateView()
    private let errorStateView = ErrorStateView()

    private var dataSource: UITableViewDiffableDataSource<Int, NewsCategory>!

    init(presenter: CategoriesPresenterProtocol) {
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

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    private func setupUI() {
        view.backgroundColor = .systemGroupedBackground
        navigationItem.title = "Categories"
        navigationItem.largeTitleDisplayMode = .never

        headerStackView.addArrangedSubview(titleLabel)
        headerStackView.addArrangedSubview(subtitleLabel)
        tableView.delegate = self

        view.addSubview(headerStackView)
        view.addSubview(tableView)
        view.addSubview(loadingView)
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
        headerStackView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(16)
            make.leading.trailing.equalToSuperview().inset(16)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(headerStackView.snp.bottom).offset(16)
            make.leading.trailing.bottom.equalToSuperview()
        }

        loadingView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }

        emptyStateView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }

        errorStateView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
    }

    private func setupDataSource() {
        tableView.register(CategoryCell.self, forCellReuseIdentifier: CategoryCell.reuseIdentifier)

        dataSource = UITableViewDiffableDataSource<Int, NewsCategory>(tableView: tableView) { tableView, indexPath, category in
            guard let cell = tableView.dequeueReusableCell(
                withIdentifier: CategoryCell.reuseIdentifier,
                for: indexPath
            ) as? CategoryCell else {
                return UITableViewCell()
            }
            cell.configure(with: category)
            return cell
        }
    }

    func render(state: CategoriesPresenter.ViewState) {
        switch state {
        case .loading:
            tableView.isHidden = true
            emptyStateView.isHidden = true
            errorStateView.isHidden = true
            loadingView.startAnimating()
        case .loaded:
            loadingView.stopAnimating()
            emptyStateView.isHidden = true
            errorStateView.isHidden = true
            tableView.isHidden = false
            applySnapshot(categories: presenter.categories)
        case .empty:
            loadingView.stopAnimating()
            errorStateView.isHidden = true
            tableView.isHidden = true
            emptyStateView.configure(
                title: "No Categories",
                message: "There are no categories to show right now.",
                systemImage: "newspaper"
            )
            emptyStateView.isHidden = false
        case .error(let message):
            loadingView.stopAnimating()
            emptyStateView.isHidden = true
            tableView.isHidden = true
            errorStateView.configure(message: message)
            errorStateView.isHidden = false
        }
    }

    private func applySnapshot(categories: [NewsCategory]) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, NewsCategory>()
        snapshot.appendSections([0])
        snapshot.appendItems(categories, toSection: 0)
        dataSource.apply(snapshot, animatingDifferences: false)
    }
}

extension CategoriesViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter.didSelectCategory(at: indexPath.row)
    }
}
