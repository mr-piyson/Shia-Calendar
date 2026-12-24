import 'package:flutter_test/flutter_test.dart';
import 'package:shia_calendar/core/calendar_models.dart';
import 'package:shia_calendar/core/override_merge.dart';

void main() {
  test('rejected bad override for missing signature', () async {
    final result = await const OverrideMerge().merge(
      jsonText: '{"version":4,"months":[]}',
      publicKeyBase64: '',
      storedVersion: 3,
    );
    expect(result.overrides, isNull);
    expect(result.reason, 'Missing signature');
  });

  test('rejected bad override for lower version', () async {
    final result = await const OverrideMerge().merge(
      jsonText: '{"version":2,"months":[],"signature":"AAAA"}',
      publicKeyBase64: '',
      storedVersion: 3,
    );
    expect(result.overrides, isNull);
    expect(result.reason, 'Override version is not higher than stored version');
  });

  test('rejects malformed JSON', () async {
    final result = await const OverrideMerge().merge(
      jsonText: '{',
      publicKeyBase64: '',
      storedVersion: 3,
    );
    expect(result.overrides, isNull);
    expect(result.reason, 'Invalid JSON');
  });

  test('announced month is marked and later estimated month stays valid', () {
    final base = [
      MonthRecord(
        profileId: 'naked_eye_bh',
        hijri: const HijriDate(1449, 1, 1),
        gregorianStart: DateTime(2027, 6, 6),
        status: 'published',
      ),
      MonthRecord(
        profileId: 'naked_eye_bh',
        hijri: const HijriDate(1449, 2, 1),
        gregorianStart: DateTime(2027, 7, 6),
        status: 'estimated',
      ),
    ];
    final merged = const OverrideMerge().mergeMonths(base, {
      'months': [
        {'profile': 'naked_eye_bh', 'h': '1449-01', 'start': '2027-06-07'},
      ],
    });
    expect(merged, isNotNull);
    expect(merged![0].status, 'announced');
    expect(merged[1].status, 'estimated');
    expect(
      merged[1].gregorianStart.difference(merged[0].gregorianStart).inDays,
      30,
    );
  });
}
