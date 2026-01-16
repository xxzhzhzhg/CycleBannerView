// MARK: - BannerView
private lazy var bannerView: CycleBannerView = {
    var config = CycleBannerView.BannerConfig()
    config.autoScrollInterval = 2.0
    config.enableAutoScroll = true
    config.enableInfiniteScroll = true
    config.indicatorPosition = .topLeft(top: 20, left: 20)
    return CycleBannerView(config: config)
}()

private func setupBanner() {

    view.addSubview(bannerView)
    bannerView.snp.makeConstraints { make in
        make.top.left.right.equalToSuperview()
        make.height.equalTo(200)
    }
    
    let items = [
        CycleBannerView.BannerItem(imageURL: imageUrl),
        CycleBannerView.BannerItem(localImage: UIImage(named: "banner_image")),
        CycleBannerView.BannerItem(imageURL: imageUrl)
    ]
    
    bannerView.configure(items: items) { index, item in
        print("点击了第 \(index) 个 Banner: \(item.title ?? "")")
    }
    
    
<!--    bannerView.registerCell(CustomCell.self, forCellWithReuseIdentifier: CustomCell.Identifier)-->
<!--        -->
<!--    bannerView.configureDataSource(dataSourceCount: { [weak self] in-->
<!--        self?.photo.count ?? 0-->
<!--    }, cellConfiguration: { [weak self] cell, index in-->
<!--        -->
<!--        guard let self = self, let customCell = cell  as? CustomCell else { return }-->
<!--        customCell.configure(with: self.photo[index])-->
<!--        -->
<!--    }, onItemTap: { [weak self] cell, index  in-->
<!--        guard let self = self, let customCell = cell  as? CustomCell else { return }-->
<!--        self.showPhotoBrowser(index: index, sourceView: customCell.imageView)-->
<!--    })-->
}
