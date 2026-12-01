import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reserve/core/platform/document_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const documents = DocumentService();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(DocumentService.channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('le sélecteur de fichiers est réservé à Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(documents.supportsFiles, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(documents.supportsFiles, isFalse);
  });

  test(
    'export transmet le JSON au canal natif et respecte une annulation',
    () async {
      messenger.setMockMethodCallHandler(DocumentService.channel, (call) async {
        expect(call.method, 'export');
        expect(call.arguments, {'json': '{"lots":[]}'});
        return false;
      });
      expect(await documents.save('{"lots":[]}'), isFalse);
    },
  );

  test('import retourne le texte ou null si le sélecteur est annulé', () async {
    messenger.setMockMethodCallHandler(DocumentService.channel, (call) async {
      expect(call.method, 'import');
      return '{"lots":[]}';
    });
    expect(await documents.open(), '{"lots":[]}');
    messenger.setMockMethodCallHandler(
      DocumentService.channel,
      (_) async => null,
    );
    expect(await documents.open(), isNull);
  });

  test('erreur native transmise pour affichage dans la page', () async {
    messenger.setMockMethodCallHandler(DocumentService.channel, (_) async {
      throw PlatformException(code: 'file', message: 'Échec simulé');
    });
    await expectLater(documents.open(), throwsA(isA<PlatformException>()));
    await expectLater(documents.save('{}'), throwsA(isA<PlatformException>()));
  });
}
