import SnapKit
import UIKit
import WebKit

@MainActor
protocol ArticleDetailViewProtocol: AnyObject {
    func render(state: ArticleDetailPresenter.ViewState)
    func load(request: URLRequest)
    func presentShare(url: URL)
}

final class ArticleDetailViewController: UIViewController, ArticleDetailViewProtocol {
    private let presenter: ArticleDetailPresenterProtocol

    private let headerView = UIView()

    private let backButton: UIButton = {
        let button = UIButton(type: .system)
        let image = UIImage(
            systemName: "arrow.left",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        )
        button.setImage(image, for: .normal)
        button.tintColor = .label
        button.backgroundColor = .secondarySystemGroupedBackground
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.06
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.accessibilityLabel = "Back"
        return button
    }()

    private let urlContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemFill
        view.layer.cornerRadius = 22
        return view
    }()

    private let lockImageView: UIImageView = {
        let imageView = UIImageView(
            image: UIImage(
                systemName: "lock.fill",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .medium)
            )
        )
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .secondaryLabel
        return imageView
    }()

    private let urlLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()

    private let shareButton: UIButton = {
        let button = UIButton(type: .system)
        let image = UIImage(
            systemName: "square.and.arrow.up",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        )
        button.setImage(image, for: .normal)
        button.tintColor = .label
        button.backgroundColor = .secondarySystemGroupedBackground
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.06
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.accessibilityLabel = "Share"
        return button
    }()

    private let webView: WKWebView = {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground
        return webView
    }()

    private let loadingView = LoadingView()
    private let errorStateView = ErrorStateView()

    init(presenter: ArticleDetailPresenterProtocol) {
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let borderColor = UIColor.separator.resolvedColor(with: traitCollection).cgColor
        backButton.layer.borderColor = borderColor
        shareButton.layer.borderColor = borderColor
        let shadowPath = UIBezierPath(
            roundedRect: backButton.bounds,
            cornerRadius: 22
        ).cgPath
        backButton.layer.shadowPath = shadowPath
        shareButton.layer.shadowPath = shadowPath
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never

        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        shareButton.addTarget(self, action: #selector(shareTapped), for: .touchUpInside)
        urlLabel.text = presenter.displayURLString
        webView.navigationDelegate = self

        errorStateView.onRetry = { [weak self] in
            self?.presenter.retry()
        }

        view.addSubview(headerView)
        headerView.addSubview(backButton)
        headerView.addSubview(urlContainerView)
        urlContainerView.addSubview(lockImageView)
        urlContainerView.addSubview(urlLabel)
        headerView.addSubview(shareButton)
        view.addSubview(webView)
        view.addSubview(loadingView)
        view.addSubview(errorStateView)

        loadingView.isUserInteractionEnabled = false
        errorStateView.isHidden = true
    }

    private func setupConstraints() {
        headerView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(16)
            make.leading.trailing.equalToSuperview().inset(16)
            make.height.equalTo(44)
        }

        backButton.snp.makeConstraints { make in
            make.leading.centerY.equalToSuperview()
            make.width.height.equalTo(44)
        }

        shareButton.snp.makeConstraints { make in
            make.trailing.centerY.equalToSuperview()
            make.width.height.equalTo(44)
        }

        urlContainerView.snp.makeConstraints { make in
            make.centerX.centerY.equalToSuperview()
            make.height.equalTo(44)
            make.leading.greaterThanOrEqualTo(backButton.snp.trailing).offset(12)
            make.trailing.lessThanOrEqualTo(shareButton.snp.leading).offset(-12)
        }

        lockImageView.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(12)
            make.centerY.equalToSuperview()
            make.width.equalTo(12)
            make.height.equalTo(14)
        }

        urlLabel.snp.makeConstraints { make in
            make.leading.equalTo(lockImageView.snp.trailing).offset(6)
            make.trailing.equalToSuperview().inset(14)
            make.centerY.equalToSuperview()
        }

        webView.snp.makeConstraints { make in
            make.top.equalTo(headerView.snp.bottom).offset(16)
            make.leading.trailing.bottom.equalToSuperview()
        }

        loadingView.snp.makeConstraints { make in
            make.edges.equalTo(webView)
        }

        errorStateView.snp.makeConstraints { make in
            make.edges.equalTo(webView)
        }
    }

    func render(state: ArticleDetailPresenter.ViewState) {
        switch state {
        case .loading:
            errorStateView.isHidden = true
            webView.isHidden = false
            loadingView.startAnimating()
        case .loaded:
            errorStateView.isHidden = true
            webView.isHidden = false
            loadingView.stopAnimating()
        case .error(let message):
            loadingView.stopAnimating()
            webView.isHidden = true
            errorStateView.configure(message: message)
            errorStateView.isHidden = false
        }
    }

    func load(request: URLRequest) {
        webView.stopLoading()
        webView.load(request)
    }

    func presentShare(url: URL) {
        guard presentedViewController == nil else {
            return
        }
        let activityViewController = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )
        if let popover = activityViewController.popoverPresentationController {
            popover.sourceView = shareButton
            popover.sourceRect = shareButton.bounds
        }
        present(activityViewController, animated: true)
    }

    @objc private func backTapped() {
        presenter.didTapBack()
    }

    @objc private func shareTapped() {
        presenter.didTapShare()
    }
}

extension ArticleDetailViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        presenter.webViewDidCommitNavigation()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        presenter.webViewDidFinishLoading()
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        handleNavigationFailure(error)
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        handleNavigationFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        presenter.webViewDidFailLoading(message: "The page could not be loaded. Please try again.")
    }

    private func handleNavigationFailure(_ error: Error) {
        let nsError = error as NSError
        guard !(
            nsError.domain == NSURLErrorDomain
                && nsError.code == NSURLErrorCancelled
        ) else {
            return
        }
        presenter.webViewDidFailLoading(message: error.localizedDescription)
    }
}
