import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/core/utils/app_link_parser.dart';

void main() {
  test('parses custom menu links', () {
    expect(tableIdFromAppLink(Uri.parse('myapp://menu?table=12')), '12');
  });

  test('parses HTTPS menu links', () {
    expect(
      tableIdFromAppLink(Uri.parse('https://links.example.com/menu?table=12')),
      '12',
    );
  });

  test('rejects unsupported routes and missing table IDs', () {
    expect(tableIdFromAppLink(Uri.parse('myapp://profile?table=12')), isNull);
    expect(tableIdFromAppLink(Uri.parse('myapp://menu?table=%20')), isNull);
  });
}
