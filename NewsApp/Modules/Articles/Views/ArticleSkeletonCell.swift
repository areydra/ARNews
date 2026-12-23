import SnapKit
import UIKit

final class ArticleSkeletonCell: UITableViewCell {
    static let reuseIdentifier = String(describing: ArticleSkeletonCell.self)

    private let cardView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemGroupedBackground
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.05
        view.layer.shadowRadius = 8
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        return view
    }()

    private let thumbnailContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 12
        view.clipsToBounds = true
        return view
    }()

    private let thumbnailPlaceholderImageView: UIImageView = {
        let configuration = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        let imageView = UIImageView(
            image: UIImage(systemName: "photo", withConfiguration: configuration)
        )
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemGray4
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
            for: .systemFont(ofSize: 15, weight: .semibold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .clear
        label.numberOfLines = 3
        label.lineBreakMode = .byTruncatingTail
        label.text = "Placeholder article title spanning two lines for skeleton layout."
        return label
    }()

    private let calendarImageView: UIImageView = {
        let configuration = UIImage.SymbolConfiguration(pointSize: 11, weight: .regular)
        let imageView = UIImageView(
            image: UIImage(systemName: "calendar", withConfiguration: configuration)
        )
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemGray4
        return imageView
    }()

    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .clear
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.text = "00 Mon, 0000"
        return label
    }()

    private let datePlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 4
        return view
    }()

    private let titleFirstPlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 7
        return view
    }()

    private let titleSecondPlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 7
        return view
    }()

    private let titlePlaceholderStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .leading
        stackView.distribution = .fillEqually
        stackView.spacing = 4
        return stackView
    }()

    private let dateStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 4
        return stackView
    }()

    private let textStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .fill
        stackView.spacing = 6
        return stackView
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
        setupConstraints()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        cardView.layer.shadowPath = UIBezierPath(
            roundedRect: cardView.bounds,
            cornerRadius: 16
        ).cgPath
    }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        accessibilityLabel = "Loading article"

        contentView.addSubview(cardView)
        cardView.addSubview(thumbnailContainerView)
        thumbnailContainerView.addSubview(thumbnailPlaceholderImageView)
        cardView.addSubview(textStackView)
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(dateStackView)
        dateStackView.addArrangedSubview(calendarImageView)
        dateStackView.addArrangedSubview(dateLabel)
        cardView.addSubview(titlePlaceholderStackView)
        titlePlaceholderStackView.addArrangedSubview(titleFirstPlaceholderView)
        titlePlaceholderStackView.addArrangedSubview(titleSecondPlaceholderView)
        cardView.addSubview(datePlaceholderView)
    }

    private func setupConstraints() {
        cardView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(16)
            make.top.bottom.equalToSuperview().inset(6)
            make.height.greaterThanOrEqualTo(120)
        }

        thumbnailContainerView.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(12)
            make.centerY.equalTo(textStackView.snp.centerY)
            make.width.height.equalTo(96)
        }

        thumbnailPlaceholderImageView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.width.height.equalTo(28)
        }

        textStackView.snp.makeConstraints { make in
            make.leading.equalTo(thumbnailContainerView.snp.trailing).offset(12)
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.top.greaterThanOrEqualToSuperview().inset(12)
            make.bottom.lessThanOrEqualToSuperview().inset(12)
        }

        calendarImageView.snp.makeConstraints { make in
            make.width.height.equalTo(14)
        }

        datePlaceholderView.snp.makeConstraints { make in
            make.leading.trailing.equalTo(dateLabel)
            make.centerY.equalTo(dateLabel)
            make.height.equalTo(dateLabel)
        }

        titlePlaceholderStackView.snp.makeConstraints { make in
            make.edges.equalTo(titleLabel)
        }

        titleFirstPlaceholderView.snp.makeConstraints { make in
            make.width.equalTo(titlePlaceholderStackView.snp.width)
        }

        titleSecondPlaceholderView.snp.makeConstraints { make in
            make.width.equalTo(titlePlaceholderStackView.snp.width).multipliedBy(0.68)
        }
    }
}
