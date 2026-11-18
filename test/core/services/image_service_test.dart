import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/services/image_service.dart';

class MockImagePicker extends Mock implements ImagePicker {}

void main() {
  late MockImagePicker mockPicker;
  late ImageService imageService;

  setUp(() {
    mockPicker = MockImagePicker();
    imageService = ImageService(picker: mockPicker);
  });

  test('pickImage calls ImagePicker with correct options', () async {
    final xFile = XFile('/tmp/test_image.jpg');
    when(
      () => mockPicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      ),
    ).thenAnswer((_) async => xFile);

    final result = await imageService.pickImage(ImageSource.gallery);

    expect(result, equals(xFile));
    verify(
      () => mockPicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      ),
    ).called(1);
  });

  test('pickImage returns null on exception', () async {
    when(
      () => mockPicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      ),
    ).thenThrow(Exception('Camera unavailable'));

    final result = await imageService.pickImage(ImageSource.camera);

    expect(result, isNull);
  });

  test('deleteImage handles null or empty path safely without error', () async {
    await expectLater(imageService.deleteImage(null), completes);
    await expectLater(imageService.deleteImage(''), completes);
  });
}

