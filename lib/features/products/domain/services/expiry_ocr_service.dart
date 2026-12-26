import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'expiry_date_parser.dart';

class ExpiryOcrResult {
  final String rawText;
  final List<ParsedExpiryCandidate> candidates;

  const ExpiryOcrResult({
    required this.rawText,
    required this.candidates,
  });

  DateTime? get bestDate => candidates.isEmpty ? null : candidates.first.date;
}

abstract class ExpiryOcrService {
  Future<ExpiryOcrResult> scanImageFile(String imagePath);
}

/// On-device OCR service powered by Google ML Kit Text Recognition.
class MlKitExpiryOcrService implements ExpiryOcrService {
  final ExpiryDateParser _parser;

  const MlKitExpiryOcrService({ExpiryDateParser? parser})
      : _parser = parser ?? const ExpiryDateParser();

  @override
  Future<ExpiryOcrResult> scanImageFile(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final rawText = recognized.text;
      final candidates = _parser.extractCandidates(rawText);
      return ExpiryOcrResult(rawText: rawText, candidates: candidates);
    } finally {
      await recognizer.close();
    }
  }
}
