import SnapKit
import UIKit

final class CategoryCell: UITableViewCell {
    static let reuseIdentifier = String(describing: CategoryCell.self)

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

    private let iconContainerView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 12
        view.clipsToBounds = true
        return view
    }()

    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
            for: .systemFont(ofSize: 15, weight: .semibold)
        )
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 0
        return label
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

    override func layoutSubviews() {
        super.layoutSubviews()
        cardView.layer.shadowPath = UIBezierPath(
            roundedRect: cardView.bounds,
            cornerRadius: cardView.layer.cornerRadius
        ).cgPath
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        nameLabel.text = nil
        iconImageView.image = nil
        iconImageView.tintColor = nil
        iconContainerView.backgroundColor = nil
        cardView.backgroundColor = .secondarySystemGroupedBackground
        accessibilityLabel = nil
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        let backgroundColor: UIColor = highlighted
            ? .tertiarySystemGroupedBackground
            : .secondarySystemGroupedBackground

        if animated {
            UIView.animate(withDuration: 0.15) {
                self.cardView.backgroundColor = backgroundColor
            }
        } else {
            cardView.backgroundColor = backgroundColor
        }
    }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        accessibilityTraits = .button

        contentView.addSubview(cardView)
        cardView.addSubview(iconContainerView)
        iconContainerView.addSubview(iconImageView)
        cardView.addSubview(nameLabel)
        cardView.addSubview(chevronImageView)
    }

    private func setupConstraints() {
        cardView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(16)
            make.top.equalToSuperview().inset(6)
            make.bottom.equalToSuperview().inset(6)
            make.height.greaterThanOrEqualTo(64)
        }

        iconContainerView.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(12)
            make.centerY.equalTo(nameLabel.snp.centerY)
            make.width.height.equalTo(44)
        }

        iconImageView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.width.height.equalTo(24)
        }

        nameLabel.snp.makeConstraints { make in
            make.leading.equalTo(iconContainerView.snp.trailing).offset(12)
            make.trailing.equalTo(chevronImageView.snp.leading).offset(-12)
            make.centerY.equalToSuperview()
            make.top.greaterThanOrEqualToSuperview().inset(10)
            make.bottom.lessThanOrEqualToSuperview().inset(10)
        }

        chevronImageView.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalTo(nameLabel.snp.centerY)
            make.width.height.equalTo(16)
        }
    }

    func configure(with category: NewsCategory) {
        nameLabel.text = category.title

        let symbolConfiguration = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        iconImageView.image = UIImage(systemName: category.iconName, withConfiguration: symbolConfiguration)

        let palette = palette(for: category)
        iconImageView.tintColor = palette.tint
        iconContainerView.backgroundColor = palette.background
        cardView.backgroundColor = .secondarySystemGroupedBackground

        accessibilityLabel = category.title
    }

    private func palette(for category: NewsCategory) -> (background: UIColor, tint: UIColor) {
        switch category {
        case .business:
            return (.systemIndigo.withAlphaComponent(0.16), .systemIndigo)
        case .entertainment:
            return (.systemPink.withAlphaComponent(0.16), .systemPink)
        case .general:
            return (.systemBlue.withAlphaComponent(0.16), .systemBlue)
        case .health:
            return (.systemMint.withAlphaComponent(0.24), .systemRed)
        case .science:
            return (.systemPurple.withAlphaComponent(0.16), .systemPurple)
        case .sports:
            return (.systemOrange.withAlphaComponent(0.16), .systemOrange)
        case .technology:
            return (.systemIndigo.withAlphaComponent(0.16), .systemIndigo)
        }
    }
}
