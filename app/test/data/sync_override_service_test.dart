import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shia_calendar/data/sync_override_service.dart';

void main() {
  test('sync reports missing CDN configuration', () async {
    final service = SyncOverrideService(
      url: '',
      publicKeyBase64: '',
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    addTearDown(service.close);

    final result = await service.sync();
    expect(result.version, isNull);
    expect(result.error, 'Override CDN URL is not configured');
  });

  test('sync reports missing public key before download', () async {
    var requested = false;
    final service = SyncOverrideService(
      url: 'https://example.invalid/overrides.json',
      publicKeyBase64: '',
      client: MockClient((request) async {
        requested = true;
        return http.Response('{}', 200);
      }),
    );
    addTearDown(service.close);

    final result = await service.sync();
    expect(requested, isFalse);
    expect(result.error, 'Override public key is not configured');
  });

  test('sync surfaces HTTP download failure', () async {
    final service = SyncOverrideService(
      url: 'https://example.invalid/overrides.json',
      publicKeyBase64: base64Encode(List<int>.filled(32, 1)),
      client: MockClient((_) async => http.Response('not found', 404)),
    );
    addTearDown(service.close);

    final result = await service.sync();
    expect(result.error, 'Override download failed with HTTP 404');
  });
}
