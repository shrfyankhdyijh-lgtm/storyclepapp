import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ad_service.dart';
import 'mock_ad_adapter.dart';

final adServiceProvider = Provider<AdService>((ref) => const MockAdAdapter());
