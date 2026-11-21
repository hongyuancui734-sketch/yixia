import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/utils/time_format.dart';

void main() {
  final now = DateTime(2026, 11, 21, 14, 5);

  test('recent time boundaries and same-day time', () {
    expect(
      formatTime(now.subtract(const Duration(seconds: 59)), now: now),
      '刚刚',
    );
    expect(
      formatTime(now.subtract(const Duration(minutes: 1)), now: now),
      '1 分钟前',
    );
    expect(
      formatTime(now.subtract(const Duration(minutes: 59)), now: now),
      '59 分钟前',
    );
    expect(
      formatTime(now.subtract(const Duration(hours: 1)), now: now),
      '今天 13:05',
    );
  });

  test('calendar dates across midnight, month and year boundaries', () {
    expect(
      formatTime(DateTime(2026, 11, 20, 23, 59), now: DateTime(2026, 11, 21)),
      '昨天',
    );
    expect(
      formatTime(DateTime(2026, 10, 31), now: DateTime(2026, 11, 1)),
      '昨天',
    );
    expect(formatTime(DateTime(2025, 12, 31), now: DateTime(2026, 1, 1)), '昨天');
    expect(formatTime(DateTime(2026, 1, 2), now: now), '2026年1月2日');
  });

  test('UTC instants use local display and preserve non-date labels', () {
    final value = DateTime(2026, 11, 21, 12, 3);
    expect(
      formatStoredTime(value.toUtc().toIso8601String(), now: now),
      '今天 12:03',
    );
    expect(formatStoredTime('刚刚', now: now), '刚刚');
    expect(formatStoredTime('', now: now), '');
  });

  test('future timestamps do not become elapsed-time labels', () {
    expect(formatTime(DateTime(2026, 11, 21, 14, 6), now: now), '今天 14:06');
    expect(formatTime(DateTime(2026, 11, 22), now: now), '2026年11月22日');
  });
}
