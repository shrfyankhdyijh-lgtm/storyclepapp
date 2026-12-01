import 'ad_service.dart';

/// Development adapter. No network or ad SDK is used in Phase 1.
final class MockAdAdapter implements AdService {
  const MockAdAdapter();

  @override
  Future<bool> showRewarded({required String placement}) async => true;

  @override
  Future<void> showInterstitial({required String placement}) async {}
}
