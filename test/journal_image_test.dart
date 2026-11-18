import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:flutter_application_1/models/journal_entry.dart';
import 'package:flutter_application_1/services/journal_image_service.dart';
import 'package:flutter_application_1/widgets/journal_image.dart';

void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aBZkAAAAASUVORK5CYII=',
  );
  final webPath = Uri.dataFromBytes(png, mimeType: 'image/png').toString();
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('myhero_journal_image_');
    Hive.init(directory.path);
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(JournalEntryAdapter());
    }
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'web photo survives closing and reopening encrypted journal storage',
    () async {
      final cipher = HiveAesCipher(List.generate(32, (index) => index));
      var box = await Hive.openBox<JournalEntry>(
        'journal_entries',
        encryptionCipher: cipher,
      );
      await box.put(
        'entry',
        JournalEntry(
          id: 'entry',
          title: 'Photo',
          content: 'Persisted attachment',
          imagePaths: [webPath],
        ),
      );
      await box.close();
      box = await Hive.openBox<JournalEntry>(
        'journal_entries',
        encryptionCipher: cipher,
      );
      expect(await loadJournalImage(box.get('entry')!.imagePaths.single), png);
    },
  );

  test('existing native photo paths still load', () async {
    final file = File('${directory.path}/photo.png');
    await file.writeAsBytes(png);
    expect(await loadJournalImage(file.path), png);
  });

  testWidgets('stored web photo renders without a file image provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: JournalImage(path: webPath, width: 86, height: 86)),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect(tester.takeException(), isNull);
  });
}
