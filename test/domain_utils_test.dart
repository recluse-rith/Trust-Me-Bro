import 'package:flutter_test/flutter_test.dart';
import 'package:trust_me_bro/data/repositories/domain_utils.dart';

void main() {
  test('normalizes URL into domain', () {
    expect(DomainUtils.normalize('https://www.Example.com/about'), 'example.com');
  });

  test('validates a domain', () {
    expect(DomainUtils.isValid('example.com'), isTrue);
    expect(DomainUtils.isValid('not a domain'), isFalse);
  });
}
