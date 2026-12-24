import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'calendar_models.dart';

class OverrideMergeResult {
  const OverrideMergeResult.accepted(this.overrides)
      : reason = null;

  const OverrideMergeResult.rejected(this.reason)
      : overrides = null;

  final Map<String, dynamic>? overrides;
  final String? reason;
}

class OverrideMerge {
  const OverrideMerge();

  List<MonthRecord>? mergeMonths(
    List<MonthRecord> base,
    Map<String, dynamic> overrides,
  ) {
    final sorted = [...base]
      ..sort((a, b) => a.gregorianStart.compareTo(b.gregorianStart));

    final replacements = <String, DateTime>{};
    final months = overrides['months'];
    if (months is! List) {
      return null;
    }
    for (final month in months) {
      if (month is Map && month['h'] is String && month['start'] is String) {
        final h = month['h'] as String;
        final start = DateTime.tryParse(month['start'] as String);
        if (start != null) {
          replacements[h] = DateTime(start.year, start.month, start.day);
        }
      }
    }
    if (replacements.isEmpty) {
      return sorted;
    }

    final lengths = <MonthRecord, int>{};
    for (var i = 0; i < sorted.length; i++) {
      final next = i + 1 < sorted.length
          ? sorted[i + 1].gregorianStart
          : sorted[i].gregorianStart.add(const Duration(days: 30));
      lengths[sorted[i]] = next.difference(sorted[i].gregorianStart).inDays;
    }

    final rebuilt = <MonthRecord>[];
    DateTime? previousStart;
    for (var i = 0; i < sorted.length; i++) {
      final current = sorted[i];
      final key = '${current.hijri.year}-${current.hijri.month.toString().padLeft(2, '0')}';
      if (replacements.containsKey(key)) {
        final announcedStart = replacements[key]!;
        rebuilt.add(MonthRecord(
          profileId: current.profileId,
          hijri: current.hijri,
          gregorianStart: announcedStart,
          status: 'announced',
        ));
        previousStart = announcedStart;
      } else if (current.status == 'announced' || current.status == 'published') {
        rebuilt.add(MonthRecord(
          profileId: current.profileId,
          hijri: current.hijri,
          gregorianStart: current.gregorianStart,
          status: current.status,
        ));
        previousStart = current.gregorianStart;
      } else {
        final previousLength = i > 0 ? lengths[sorted[i - 1]] ?? 30 : 30;
        final recalculatedStart =
            previousStart?.add(Duration(days: previousLength));
        if (recalculatedStart == null) {
          rebuilt.add(current);
        } else {
          rebuilt.add(MonthRecord(
            profileId: current.profileId,
            hijri: current.hijri,
            gregorianStart: recalculatedStart,
            status: 'estimated',
          ));
          previousStart = recalculatedStart;
        }
      }
    }

    for (var i = 0; i < rebuilt.length - 1; i++) {
      final length = rebuilt[i + 1].gregorianStart
          .difference(rebuilt[i].gregorianStart)
          .inDays;
      if (length < 29 || length > 30) {
        return null;
      }
    }
    return rebuilt;
  }

  Future<OverrideMergeResult> merge({
    required String jsonText,
    required String publicKeyBase64,
    required int storedVersion,
  }) async {
    Map<String, dynamic> document;
    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) {
        return const OverrideMergeResult.rejected('Override is not a JSON object');
      }
      document = Map<String, dynamic>.from(decoded);
    } on FormatException {
      return const OverrideMergeResult.rejected('Invalid JSON');
    }

    final signatureText = document['signature'];
    if (signatureText is! String) {
      return const OverrideMergeResult.rejected('Missing signature');
    }

    final version = document['version'];
    if (version is! int || version <= storedVersion) {
      return const OverrideMergeResult.rejected(
        'Override version is not higher than stored version',
      );
    }

    final unsigned = Map<String, dynamic>.from(document)..remove('signature');
    final canonical = _canonicalJson(unsigned);
    List<int> publicKeyBytes;
    List<int> signatureBytes;
    try {
      publicKeyBytes = base64Decode(publicKeyBase64);
      signatureBytes = base64Decode(signatureText);
    } on FormatException {
      return const OverrideMergeResult.rejected('Invalid signature encoding');
    }
    if (publicKeyBytes.length != 32 || signatureBytes.length != 64) {
      return const OverrideMergeResult.rejected('Invalid signature encoding');
    }

    final publicKey = SimplePublicKey(
      Uint8List.fromList(publicKeyBytes),
      type: KeyPairType.ed25519,
    );
    final signature = Signature(
      Uint8List.fromList(signatureBytes),
      publicKey: publicKey,
    );
    final valid = await Ed25519().verify(
      utf8.encode(canonical),
      signature: signature,
    );
    if (!valid) {
      return const OverrideMergeResult.rejected('Invalid signature');
    }

    final months = document['months'];
    if (months is! List) {
      return const OverrideMergeResult.rejected('Missing months');
    }
    for (final month in months) {
      if (month is! Map ||
          month['profile'] is! String ||
          month['h'] is! String ||
          month['start'] is! String) {
        return const OverrideMergeResult.rejected('Invalid month override');
      }
      final start = month['start'] as String;
      final parsed = DateTime.tryParse(start);
      if (parsed == null) {
        return const OverrideMergeResult.rejected('Invalid month start');
      }
    }
    return OverrideMergeResult.accepted(document);
  }

  String _canonicalJson(dynamic value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()
        ..sort();
      final entries = keys.map((key) {
        final encodedKey = jsonEncode(key);
        return '$encodedKey:${_canonicalJson(value[key])}';
      });
      return '{${entries.join(',')}}';
    }
    if (value is List) {
      return '[${value.map(_canonicalJson).join(',')}]';
    }
    return jsonEncode(value);
  }
}
