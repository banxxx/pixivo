/// Public information only; no purchase, login or browser-session access.
abstract interface class BlockingLinks {
  Future<bool> openPremiumInformation();
}

final premiumInformationUri = Uri.parse('https://www.pixiv.net/premium.php');
