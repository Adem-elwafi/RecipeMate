import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:recipemate/core/services/storage_service.dart';

void main() {
  group('StorageService Base64 size guard', () {
    test(
      'rejects images larger than 500,000 raw bytes with French message',
      () async {
        final service = StorageService();
        final bigFile = XFile.fromData(
          Uint8List(500001),
          name: 'big.jpg',
          mimeType: 'image/jpeg',
        );

        await expectLater(
          service.uploadImage(
            file: bigFile,
            folder: 'profile_images',
            fileName: 'uid-1',
          ),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('500 Ko'),
            ),
          ),
        );
      },
    );

    test('encodes images up to 500,000 raw bytes as data URI', () async {
      final service = StorageService();
      final okFile = XFile.fromData(
        Uint8List.fromList(<int>[1, 2, 3, 4]),
        path: 'avatar.png',
        name: 'avatar.png',
        mimeType: 'image/png',
      );

      final uri = await service.uploadImage(
        file: okFile,
        folder: 'profile_images',
        fileName: 'uid-1',
      );
      expect(uri, startsWith('data:image/png;base64,'));
    });
  });
}
