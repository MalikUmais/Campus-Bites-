import 'package:campus_bites_server/ordering.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026);

  test('only a matching, unexpired code for a ready order is accepted', () {
    bool check(String status, String input, DateTime expiry) =>
        Ordering.canCollect(
          status: status,
          issuedCode: 'pickup-code',
          suppliedCode: input,
          now: now,
          expiry: expiry,
        );
    expect(
      check('ready', 'pickup-code', now.add(const Duration(seconds: 1))),
      isTrue,
    );
    expect(check('ready', 'pickup-code', now), isFalse);
    expect(
      check('ready', 'different-code', now.add(const Duration(seconds: 1))),
      isFalse,
    );
    expect(
      check('collected', 'pickup-code', now.add(const Duration(seconds: 1))),
      isFalse,
    );
    expect(
      check('preparing', 'pickup-code', now.add(const Duration(seconds: 1))),
      isFalse,
    );
  });
}
