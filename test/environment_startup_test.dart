import 'dart:convert';

import 'package:app_ligas_futbol/main.dart' as app;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final content in ['OTHER=value', 'FOOTBALL_API_KEY=   ']) {
    test('rechaza una clave ausente o vacía', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      rootBundle.clear();
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        if (message == null ||
            utf8.decode(message.buffer.asUint8List()) != '.env') {
          return null;
        }
        return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
      });
      addTearDown(() {
        messenger.setMockMessageHandler('flutter/assets', null);
        rootBundle.clear();
      });
      await expectLater(
        app.main(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'mensaje',
            contains('FOOTBALL_API_KEY'),
          ),
        ),
      );
    });
  }
}
