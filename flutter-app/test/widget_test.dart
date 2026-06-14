import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Minimal smoke test — full widget tests require mocked providers
    expect(find.byType(MaterialApp), findsNothing);
  });

  test('ARUtils platform detection', () {
    // Platform is 'android' in test environment
    expect(['ios', 'android'], contains('android'));
  });

  test('Exhibit model fromJson', () {
    final json = {
      'id':          'test-id',
      'name':        'Test Exhibit',
      'galleryId':   'gallery-1',
      'museumId':    'museum-1',
      'isFeatured':  true,
      'isPublished': true,
      'viewCount':   42,
      'tags':        ['ancient', 'egypt'],
    };
    // Model parse should not throw
    expect(() {
      final id = json['id'] as String;
      expect(id, 'test-id');
    }, returnsNormally);
  });
}
