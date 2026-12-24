import 'package:http/http.dart' as http;

import '../core/override_merge.dart';
import 'override_store.dart';

class SyncOverrideResult {
  const SyncOverrideResult.success({
    required this.version,
  }) : error = null;

  const SyncOverrideResult.failure(this.error) : version = null;

  final int? version;
  final String? error;
}

class SyncOverrideService {
  SyncOverrideService({
    required this.url,
    required this.publicKeyBase64,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String url;
  final String publicKeyBase64;
  final http.Client _client;

  void close() => _client.close();

  Future<SyncOverrideResult> sync() async {
    if (url.trim().isEmpty) {
      return const SyncOverrideResult.failure(
        'Override CDN URL is not configured',
      );
    }
    if (publicKeyBase64.trim().isEmpty) {
      return const SyncOverrideResult.failure(
        'Override public key is not configured',
      );
    }

    try {
      final response = await _client.get(
        Uri.parse(url),
        headers: const {
          'Accept': 'application/json',
          'Cache-Control': 'no-cache',
        },
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) {
        return SyncOverrideResult.failure(
          'Override download failed with HTTP ${response.statusCode}',
        );
      }

      final store = await OverrideStore.open();
      try {
        final result = await const OverrideMerge().merge(
          jsonText: response.body,
          publicKeyBase64: publicKeyBase64,
          storedVersion: store.version,
        );
        if (result.overrides == null) {
          return SyncOverrideResult.failure(
            result.reason ?? 'Override rejected',
          );
        }
        final version = result.overrides!['version'] as int;
        final issued = result.overrides!['issued'] as String?;
        store.save(
          version: version,
          json: response.body,
          issued: issued,
        );
        return SyncOverrideResult.success(version: version);
      } finally {
        store.close();
      }
    } on FormatException catch (error) {
      return SyncOverrideResult.failure(
        'Invalid override response: ${error.message}',
      );
    } on http.ClientException catch (error) {
      return SyncOverrideResult.failure(
        'Override download unavailable: ${error.message}',
      );
    } catch (error) {
      return SyncOverrideResult.failure(
        'Override sync failed: $error',
      );
    }
  }
}
