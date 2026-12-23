import SnapKit
import UIKit

final class SourceCell: UITableViewCell {
    static let reuseIdentifier = String(describing: SourceCell.self)

    private let avatarView: UIView = {
        let view = UIView()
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
        label.textColor = .white
        label.textAlignment = .center
        return label
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
            for: .systemFont(ofSize: 15, weight: .semibold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        label.lineBreakMode = .byTruncatingTail
        return label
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
        imageView.tintColor = .secondaryLabel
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

    override func prepareForReuse() {
        super.prepareForReuse()
        avatarLabel.text = nil
        avatarView.backgroundColor = nil
        nameLabel.text = nil
        descriptionLabel.text = nil
        descriptionLabel.isHidden = false
        accessibilityLabel = nil
    }

    private func setupUI() {
        backgroundColor = .systemBackground
        contentView.backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .button

        contentView.addSubview(avatarView)
        avatarView.addSubview(avatarLabel)
        contentView.addSubview(textStackView)
        textStackView.addArrangedSubview(nameLabel)
        textStackView.addArrangedSubview(descriptionLabel)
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
    }

    func configure(with source: NewsSource) {
        avatarLabel.text = source.initial
        avatarView.backgroundColor = avatarColor(for: source.id)
        nameLabel.text = source.name

        let description = source.description
        descriptionLabel.text = description
        descriptionLabel.isHidden = description.isEmpty

        accessibilityLabel = description.isEmpty
            ? source.name
            : "\(source.name), \(description)"
    }

    private func avatarColor(for identifier: String) -> UIColor {
        let colors: [UIColor] = [
            .systemGreen,
            .systemRed,
            .systemGray,
            .systemOrange,
            .systemIndigo,
            .systemTeal,
            .systemPink,
            .systemPurple
        ]
        let value = identifier.unicodeScalars.reduce(0) { partialResult, scalar in
            (partialResult + Int(scalar.value)) % 4096
        }
        return colors[value % colors.count]
    }
}
