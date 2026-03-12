import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});
