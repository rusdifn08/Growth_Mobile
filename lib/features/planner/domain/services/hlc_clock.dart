import 'package:uuid/uuid.dart';

class PlannerIdGenerator {
  static const Uuid _uuid = Uuid();

  /// Generates a time-ordered UUIDv7 for offline-safe, B-Tree friendly primary keys.
  static String nextId() => _uuid.v7();

  /// Maps non-UUID offline account identifiers (e.g. 'offline-uuid') to a deterministic UUID.
  static String normalizeUserId(String rawUserId) {
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (uuidRegex.hasMatch(rawUserId)) {
      return rawUserId;
    }
    return '00000000-0000-7000-8000-000000000001';
  }
}

/// Hybrid Logical Clock (HLC) generating monotonically increasing deterministic wire strings
/// formatted as `<wall_ms_13digits>-<counter_6digits>-<device_id>`.
class HlcClock {
  int _lastWallMs = 0;
  int _counter = 0;
  final String deviceId;

  HlcClock({required this.deviceId});

  String next() {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    if (nowMs > _lastWallMs) {
      _lastWallMs = nowMs;
      _counter = 0;
    } else {
      _counter += 1;
    }
    return '${_lastWallMs.toString().padLeft(13, '0')}-${_counter.toString().padLeft(6, '0')}-$deviceId';
  }

  void observe(String remoteHlc) {
    final parsed = parse(remoteHlc);
    if (parsed.wallMs > _lastWallMs) {
      _lastWallMs = parsed.wallMs;
      _counter = parsed.counter + 1;
    } else if (parsed.wallMs == _lastWallMs && parsed.counter >= _counter) {
      _counter = parsed.counter + 1;
    }
  }

  static ({int wallMs, int counter, String deviceId}) parse(String raw) {
    final first = raw.indexOf('-');
    if (first > 0) {
      final second = raw.indexOf('-', first + 1);
      if (second > first) {
        final ms = int.tryParse(raw.substring(0, first));
        final cnt = int.tryParse(raw.substring(first + 1, second));
        final dev = raw.substring(second + 1);
        if (ms != null && cnt != null) {
          return (wallMs: ms, counter: cnt, deviceId: dev);
        }
      }
    }
    final dt = DateTime.tryParse(raw);
    return (
      wallMs: dt?.toUtc().millisecondsSinceEpoch ?? 0,
      counter: 0,
      deviceId: 'local',
    );
  }

  static int compare(String a, String b) {
    final pa = parse(a);
    final pb = parse(b);
    final msCmp = pa.wallMs.compareTo(pb.wallMs);
    if (msCmp != 0) return msCmp;
    final cntCmp = pa.counter.compareTo(pb.counter);
    if (cntCmp != 0) return cntCmp;
    return pa.deviceId.compareTo(pb.deviceId);
  }
}
