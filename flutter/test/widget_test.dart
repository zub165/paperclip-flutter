import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paperclip_client/api/paperclip_api.dart';
import 'package:paperclip_client/widgets/status_badge.dart';

void main() {
  testWidgets('status badge renders a readable label', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(status: 'in_progress')),
      ),
    );

    expect(find.text('in progress'), findsOneWidget);
  });

  group('PaperclipApi', () {
    test('requests comments oldest first so the thread reads top to bottom', () async {
      Uri? requested;
      final api = PaperclipApi(
        baseUrl: 'http://host',
        client: MockClient((request) async {
          requested = request.url;
          return http.Response('[]', 200);
        }),
      );

      await api.getComments('i1');

      expect(requested?.path, '/api/issues/i1/comments');
      expect(requested?.queryParameters['order'], 'asc');
    });

    test('a site with no Paperclip server tells the user to set one', () async {
      final api = PaperclipApi(
        baseUrl: '',
        client: MockClient((_) async => http.Response('<html>Not Found</html>', 404)),
      );

      await expectLater(
        api.getCompanies(),
        throwsA(isA<PaperclipApiException>().having((e) => e.message, 'message', contains('Settings'))),
      );
    });

    test('routing control URL follows the Paperclip host on port 11437', () {
      final api = PaperclipApi(baseUrl: 'http://192.168.4.26:3100');
      expect(api.routingControlUri().toString(), 'http://192.168.4.26:11437/status');
      expect(api.routingControlUri('/connect').path, '/connect');
    });

    test('a hung server fails with a readable error instead of loading forever', () async {
      final api = PaperclipApi(
        baseUrl: 'http://host',
        requestTimeout: const Duration(milliseconds: 50),
        client: MockClient((_) => Completer<http.Response>().future),
      );

      await expectLater(
        api.getCompanies(),
        throwsA(
          isA<PaperclipApiException>().having((e) => e.message, 'message', contains('http://host')),
        ),
      );
    });
  });
}
