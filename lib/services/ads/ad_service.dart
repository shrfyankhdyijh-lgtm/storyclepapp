/// UI code depends on this contract and never calls an ad SDK directly.
abstract interface class AdService {
  Future<bool> showRewarded({required String placement});

  Future<void> showInterstitial({required String placement});
}
