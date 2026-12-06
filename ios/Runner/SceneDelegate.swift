import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  static var privacyEnabled = true
  private var privacyCover: UIView?

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    showPrivacyCover()
  }

  override func sceneDidEnterBackground(_ scene: UIScene) {
    // Install synchronously before UIKit captures the scene snapshot.
    showPrivacyCover()
    super.sceneDidEnterBackground(scene)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    privacyCover?.removeFromSuperview()
    privacyCover = nil
  }

  func updatePrivacyCover(_ scene: UIScene) {
    if Self.privacyEnabled && scene.activationState != .foregroundActive {
      showPrivacyCover()
    } else {
      privacyCover?.removeFromSuperview()
      privacyCover = nil
    }
  }

  private func showPrivacyCover() {
    guard Self.privacyEnabled, privacyCover == nil, let window = window else { return }
    let cover = UIView(frame: window.bounds)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = .white
    let stack = UIStackView()
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    let tile = UIView()
    tile.backgroundColor = UIColor(white: 0.97, alpha: 1)
    tile.layer.cornerRadius = 16
    let symbol = UIImageView(image: UIImage(systemName: "eye.slash.fill"))
    symbol.tintColor = UIColor(red: 0.396, green: 0.427, blue: 0.471, alpha: 1)
    symbol.contentMode = .scaleAspectFit
    symbol.translatesAutoresizingMaskIntoConstraints = false
    tile.addSubview(symbol)
    NSLayoutConstraint.activate([
      tile.widthAnchor.constraint(equalToConstant: 64), tile.heightAnchor.constraint(equalToConstant: 64),
      symbol.centerXAnchor.constraint(equalTo: tile.centerXAnchor), symbol.centerYAnchor.constraint(equalTo: tile.centerYAnchor),
      symbol.widthAnchor.constraint(equalToConstant: 28), symbol.heightAnchor.constraint(equalToConstant: 28)
    ])
    let brand = UILabel()
    brand.text = "Pixivo"
    brand.font = .systemFont(ofSize: 20, weight: .semibold)
    brand.textColor = UIColor(white: 0.09, alpha: 1)
    let message = UILabel()
    message.text = "内容已隐藏"
    message.font = .systemFont(ofSize: 13)
    message.textColor = symbol.tintColor
    [tile, brand, message].forEach { stack.addArrangedSubview($0) }
    cover.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.centerXAnchor.constraint(equalTo: cover.centerXAnchor),
      stack.centerYAnchor.constraint(equalTo: cover.centerYAnchor)
    ])
    window.addSubview(cover)
    privacyCover = cover
    window.layoutIfNeeded()
  }
}
