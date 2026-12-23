import SnapKit
import UIKit

final class SourceSkeletonCell: UITableViewCell {
    static let reuseIdentifier = String(describing: SourceSkeletonCell.self)

    private let avatarView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 22
        view.clipsToBounds = true
        return view
    }()

    private let avatarLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: .systemFont(ofSize: 17, weight: .semibold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .clear
        label.textAlignment = .center
        label.text = "A"
        return label
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
            for: .systemFont(ofSize: 15, weight: .semibold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .clear
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.text = "Source Name"
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .clear
        label.numberOfLines = 2
        label.lineBreakMode = .byTruncatingTail
        label.text = "Placeholder description text used to reserve the exact two-line height of a real source row so the skeleton layout does not shift when sources finish loading."
        return label
    }()

    private let namePlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 7
        return view
    }()

    private let descriptionFirstPlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 6
        return view
    }()

    private let descriptionSecondPlaceholderView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 6
        return view
    }()

    private let descriptionPlaceholderStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .leading
        stackView.distribution = .fillEqually
        stackView.spacing = 4
        return stackView
    }()

    private let textStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .fill
        stackView.spacing = 4
        return stackView
    }()

    private let chevronImageView: UIImageView = {
        let configuration = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        let imageView = UIImageView(image: UIImage(systemName: "chevron.right", withConfiguration: configuration))
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemGray5
        return imageView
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

    private func setupUI() {
        backgroundColor = .systemBackground
        contentView.backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        accessibilityLabel = "Loading source"

        contentView.addSubview(avatarView)
        avatarView.addSubview(avatarLabel)
        contentView.addSubview(textStackView)
        textStackView.addArrangedSubview(nameLabel)
        textStackView.addArrangedSubview(descriptionLabel)
        contentView.addSubview(descriptionPlaceholderStackView)
        descriptionPlaceholderStackView.addArrangedSubview(descriptionFirstPlaceholderView)
        descriptionPlaceholderStackView.addArrangedSubview(descriptionSecondPlaceholderView)
        contentView.addSubview(namePlaceholderView)
        contentView.addSubview(chevronImageView)
    }

    private func setupConstraints() {
        avatarView.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(16)
            make.centerY.equalTo(textStackView.snp.centerY)
            make.width.height.equalTo(44)
        }

        avatarLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(4)
        }

        textStackView.snp.makeConstraints { make in
            make.leading.equalTo(avatarView.snp.trailing).offset(12)
            make.trailing.equalTo(chevronImageView.snp.leading).offset(-12)
            make.top.equalToSuperview().inset(12)
            make.bottom.equalToSuperview().inset(12)
        }

        chevronImageView.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalTo(textStackView.snp.centerY)
            make.width.height.equalTo(16)
        }

        namePlaceholderView.snp.makeConstraints { make in
            make.leading.equalTo(nameLabel.snp.leading)
            make.centerY.equalTo(nameLabel.snp.centerY)
            make.height.equalTo(nameLabel.snp.height)
            make.width.equalTo(contentView.snp.width).multipliedBy(0.36)
        }

        descriptionPlaceholderStackView.snp.makeConstraints { make in
            make.edges.equalTo(descriptionLabel)
        }

        descriptionFirstPlaceholderView.snp.makeConstraints { make in
            make.width.equalTo(descriptionPlaceholderStackView.snp.width)
        }

        descriptionSecondPlaceholderView.snp.makeConstraints { make in
            make.width.equalTo(descriptionPlaceholderStackView.snp.width).multipliedBy(0.68)
        }
    }
}
