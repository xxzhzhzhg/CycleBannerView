//
//  CycleBannerView.swift
//  System
//
//  Created by xxsdf on 2025/8/18.
//

import UIKit
import SnapKit

public struct BannerItem {
    let imageURL: String?
    let localImage: UIImage?
    let title: String?
    let data: Any?
    
    public init(imageURL: String? = nil, localImage: UIImage? = nil, title: String? = nil, data: Any? = nil) {
        self.imageURL = imageURL
        self.localImage = localImage
        self.title = title
        self.data = data
    }
}

public class CycleBannerView: UIView {
    
    public enum IndicatorPosition {
        case top(margin: CGFloat = 10)
        case topLeft(top: CGFloat = 10, left: CGFloat = 10)
        case bottom(margin: CGFloat = 10)
        case center
        case hidden
        
        var isHidden: Bool {
            if case .hidden = self { return true }
            return false
        }
        
        var margin: CGFloat {
            switch self {
            case .top(let margin), .bottom(let margin):
                return margin
            case .center, .hidden, .topLeft:
                return 0
            }
        }
    }
    
    public struct BannerConfig {
        public var autoScrollInterval: TimeInterval = 2.0
        public var enableAutoScroll: Bool = true
        public var enableManualScroll: Bool = true
        public var enableInfiniteScroll: Bool = true
        public var indicatorSpacing: CGFloat = 8
        public var indicatorSize: CGSize = CGSize(width: 16, height: 5)
        public var indicatorPosition: IndicatorPosition = .top(margin: 20)
        public var cornerRadius: CGFloat = 2.5
        public init() {}
    }
    
    public typealias BannerItemTapHandler = (UICollectionViewCell?, Int) -> Void
    public typealias DataSourceCountHandler = () -> Int
    public typealias CellConfigurationHandler = (UICollectionViewCell, Int) -> Void
    
    private var config: BannerConfig
    private var bannerItems: [BannerItem] = []
    private var onItemTap: BannerItemTapHandler?
    
    // 自定义数据源和配置
    private var customDataSourceCount: DataSourceCountHandler?
    private var customCellConfiguration: CellConfigurationHandler?
    private var customCellClass: AnyClass?
    private var customCellIdentifier: String?
    
    public  var collectionView: UICollectionView!
    private var indicatorStackView: UIStackView!
    private var indicatorDots: [UIView] = []
    private var autoScrollTimer: Timer?
    
    private var realItemCount: Int {
        return customDataSourceCount?() ?? bannerItems.count
    }
    private var displayItemCount: Int {
        config.enableInfiniteScroll && realItemCount > 1 ? realItemCount * 5 : realItemCount
    }
    
    public init(config: BannerConfig = BannerConfig()) {
        self.config = config
        super.init(frame: .zero)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        self.config = BannerConfig()
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        backgroundColor = .clear
        layer.cornerRadius = config.cornerRadius
        clipsToBounds = true
        
        setupCollectionView()
        setupIndicator()
        setupConstraints()
    }
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        collectionView.collectionViewLayout.invalidateLayout()
        UIView.performWithoutAnimation {
            collectionView.performBatchUpdates(nil, completion: nil)
        }
    }
    
    private func setupCollectionView() {
        let flowLayout = UICollectionViewFlowLayout()
        flowLayout.scrollDirection = .horizontal
        flowLayout.minimumLineSpacing = 0
        flowLayout.minimumInteritemSpacing = 0
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: flowLayout)
        collectionView.backgroundColor = .clear
        collectionView.bounces = false
        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.isScrollEnabled = config.enableManualScroll
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.register(BannerCell.self, forCellWithReuseIdentifier: BannerCell.identifier)
        addSubview(collectionView)
    }
    
    private func setupIndicator() {
        indicatorStackView = UIStackView()
        indicatorStackView.axis = .horizontal
        indicatorStackView.spacing = config.indicatorSpacing
        indicatorStackView.alignment = .center
        indicatorStackView.distribution = .equalSpacing
        
        addSubview(indicatorStackView)
    }
    
    private func setupConstraints() {
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        setupIndicatorConstraints()
    }
    
    private func setupIndicatorConstraints() {
        indicatorStackView.snp.removeConstraints()
        
        indicatorStackView.snp.makeConstraints { make in
            make.height.equalTo(config.indicatorSize.height)
            
            switch config.indicatorPosition {
            case .top(let margin):
                make.top.equalToSuperview().offset(margin)
                make.centerX.equalToSuperview()
            case .bottom(let margin):
                make.bottom.equalToSuperview().offset(-margin)
                make.centerX.equalToSuperview()
            case .center:
                make.center.equalToSuperview()
            case .hidden:
                break
            case .topLeft(top: let top, left: let left):
                make.top.equalToSuperview().offset(top)
                make.left.equalToSuperview().offset(left)
            }
        }
        
        indicatorStackView.isHidden = realItemCount <= 1 || config.indicatorPosition.isHidden
    }
    
    // MARK: - Public Methods
    
    /// 注册自定义cell
    /// - Parameters:
    ///   - cellClass: 自定义cell类
    ///   - identifier: cell标识符
    public func registerCell<T: UICollectionViewCell>(_ cellClass: T.Type, forCellWithReuseIdentifier identifier: String) {
        self.customCellClass = cellClass
        self.customCellIdentifier = identifier
        collectionView.register(cellClass, forCellWithReuseIdentifier: identifier)
    }
    
    /// 配置数据源和cell配置
    /// - Parameters:
    ///   - dataSourceCount: 数据源数量回调
    ///   - cellConfiguration: cell配置回调
    ///   - onItemTap: 点击事件回调
    public func configureDataSource(
        dataSourceCount: @escaping DataSourceCountHandler,
        cellConfiguration: @escaping CellConfigurationHandler,
        onItemTap: BannerItemTapHandler? = nil
    ) {
        self.customDataSourceCount = dataSourceCount
        self.customCellConfiguration = cellConfiguration
        self.onItemTap = onItemTap
        
        setupIndicators()
        collectionView.reloadData()
        
        DispatchQueue.main.async { [weak self] in
            self?.setupInitialPosition()
            self?.startAutoScrollIfNeeded()
        }
    }
    
    /// 刷新数据
    public func reloadData() {
        setupIndicators()
        collectionView.reloadData()
        
        DispatchQueue.main.async { [weak self] in
            self?.setupInitialPosition()
            self?.startAutoScrollIfNeeded()
        }
    }
    
    /// 使用默认BannerItem配置
    /// - Parameters:
    ///   - items: banner数据
    ///   - onItemTap: 点击事件回调
    public func configure(items: [BannerItem], onItemTap: BannerItemTapHandler? = nil) {
        self.bannerItems = items
        self.onItemTap = onItemTap
        
        // 清除自定义配置
        self.customDataSourceCount = nil
        self.customCellConfiguration = nil
        
        setupIndicators()
        collectionView.reloadData()
        
        DispatchQueue.main.async { [weak self] in
            self?.setupInitialPosition()
            self?.startAutoScrollIfNeeded()
        }
    }
    
    private func setupInitialPosition() {
        guard config.enableInfiniteScroll && realItemCount > 1 else { return }
        
        let middleIndex = realItemCount * 2 // 第三组的第一个item
        let indexPath = IndexPath(item: middleIndex, section: 0)
        collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
        updateIndicator(for: 0)
    }
    
    private func startAutoScrollIfNeeded() {
        guard config.enableAutoScroll && realItemCount > 1 else { return }
        startAutoScroll()
    }
    
    private func startAutoScroll() {
        stopAutoScroll()
        
        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: config.autoScrollInterval, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.scrollToNext()
            }
        }
        
        if let timer = autoScrollTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }
    
    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }
    
    private func scrollToNext() {
        guard realItemCount > 1 else { return }

        let visibleRect = CGRect(origin: collectionView.contentOffset, size: collectionView.bounds.size)

        guard
            let attributes = collectionView.collectionViewLayout.layoutAttributesForElements(in: visibleRect),
            !attributes.isEmpty
        else { return }

        let centerX = visibleRect.midX
        guard let currentAttr = attributes.min(by: { abs($0.center.x - centerX) < abs($1.center.x - centerX) }) else { return }

        let currentIndex = currentAttr.indexPath.item
        let nextIndex: Int
        if config.enableInfiniteScroll {
            nextIndex = currentIndex + 1
        } else {
            nextIndex = (currentIndex + 1) % realItemCount
        }

        let indexPath = IndexPath(item: nextIndex, section: 0)
        collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: true)
    }
    
    private func setupIndicators() {
        indicatorDots.forEach { $0.removeFromSuperview() }
        indicatorDots.removeAll()
        indicatorStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        guard realItemCount > 0 else { return }
        
        for _ in 0..<realItemCount {
            let dot = createIndicatorDot()
            indicatorDots.append(dot)
            indicatorStackView.addArrangedSubview(dot)
        }
        
        indicatorStackView.isHidden = realItemCount <= 1 || config.indicatorPosition.isHidden
        updateIndicator(for: 0)
        setupIndicatorConstraints()
    }
    
    private func createIndicatorDot() -> UIView {
        let dot = UIView()
        dot.backgroundColor = UIColor.white.withAlphaComponent(0.4)
        dot.layer.cornerRadius = config.indicatorSize.height / 2
        dot.snp.makeConstraints { make in
            make.size.equalTo(config.indicatorSize)
        }
        return dot
    }
    
    private func updateIndicator(for realIndex: Int) {
        guard realIndex >= 0 && realIndex < indicatorDots.count else { return }
        
        for (index, dot) in indicatorDots.enumerated() {
            dot.backgroundColor = index == realIndex ?
            UIColor.white : UIColor.white.withAlphaComponent(0.4)
        }
    }
    
    public override func willMove(toSuperview newSuperview: UIView?) {
        super.willMove(toSuperview: newSuperview)
        if newSuperview == nil {
            stopAutoScroll()
        }
    }
    
    public override func didMoveToSuperview() {
        super.didMoveToSuperview()
        if superview != nil && config.enableAutoScroll && realItemCount > 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.startAutoScroll()
            }
        }
    }
    
    deinit {
        stopAutoScroll()
    }
}

extension CycleBannerView: UICollectionViewDataSource {
    public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return displayItemCount
    }
    
    public func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let realIndex = indexPath.item % realItemCount
        
        // 如果有自定义cell配置，使用自定义cell
        if let customIdentifier = customCellIdentifier,
           let customConfiguration = customCellConfiguration {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: customIdentifier, for: indexPath)
            customConfiguration(cell, realIndex)
            return cell
        }
        
        // 否则使用默认的BannerCell
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BannerCell.identifier, for: indexPath) as! BannerCell
        let item = bannerItems[realIndex]
        cell.configure(with: item)
        return cell
    }
}

extension CycleBannerView: UICollectionViewDelegateFlowLayout {
    public func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }
    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let realIndex = indexPath.item % realItemCount
        let cell = collectionView.cellForItem(at: indexPath)
        if customDataSourceCount != nil {
            onItemTap?(cell, realIndex)
        } else {
            onItemTap?(cell, realIndex)
        }
    }
}

extension CycleBannerView: UIScrollViewDelegate {
   public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        handleScrollEnd()
    }
    
    public func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        handleScrollEnd()
    }
    
    public func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate {
            handleScrollEnd()
        }
    }
    
    private func handleScrollEnd() {
        let visibleRect = CGRect(origin: collectionView.contentOffset, size: collectionView.bounds.size)

        guard
            let attributes = collectionView.collectionViewLayout.layoutAttributesForElements(in: visibleRect),
            !attributes.isEmpty
        else { return }

        let centerX = visibleRect.midX
        guard let closestAttr = attributes.min(by: { abs($0.center.x - centerX) < abs($1.center.x - centerX) }) else { return }

        let validIndex = closestAttr.indexPath.item
        let realIndex = validIndex % realItemCount

        // 滚动到正确位置
        collectionView.scrollToItem(at: IndexPath(item: validIndex, section: 0), at: .centeredHorizontally, animated: false)

        updateIndicator(for: realIndex)

        // 无限滚动回中间区域
        if config.enableInfiniteScroll && realItemCount > 1 {
            if validIndex < realItemCount || validIndex >= realItemCount * 2 {
                let targetIndex = realItemCount + realIndex
                let targetIndexPath = IndexPath(item: targetIndex, section: 0)
                collectionView.scrollToItem(at: targetIndexPath, at: .centeredHorizontally, animated: false)
            }
        }

        if config.enableAutoScroll {
            startAutoScroll()
        }
    }
    
    public func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        stopAutoScroll()
    }
}

public class BannerCell: UICollectionViewCell {
    public static let identifier = "BannerCell"
    
    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        contentView.addSubview(imageView)
        
        titleLabel.textColor = .white
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        titleLabel.textAlignment = .center
        titleLabel.backgroundColor = UIColor.black.withAlphaComponent(0.3)
        contentView.addSubview(titleLabel)
        
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        titleLabel.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            make.height.equalTo(40)
        }
    }
    
    public func configure(with item: BannerItem) {
        if let localImage = item.localImage {
            imageView.image = localImage
        } else if let imageURL = item.imageURL {
            imageView.sd_setImage(with: URL(string: imageURL))
        }
        
        if let title = item.title, !title.isEmpty {
            titleLabel.text = title
            titleLabel.isHidden = false
        } else {
            titleLabel.isHidden = true
        }
    }
}
