import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/courier_label.dart';

class OcrResult {
  final String text;
  final List<String> blocks;
  final List<ScannedCode> codes;
  const OcrResult(this.text, this.blocks, this.codes);
}

class OcrService {
  // Use TextRecognitionScript.devanagiri for Nepali / Hindi labels.
  final TextRecognizer _recognizer =
  TextRecognizer(script: TextRecognitionScript.latin);
  final BarcodeScanner _barcodes = BarcodeScanner();

  Future<OcrResult> scan(String imagePath) async {
    final input = InputImage.fromFilePath(imagePath);

    final text = await _recognizer.processImage(input);
    final barcodes = await _barcodes.processImage(input);

    final codes = <ScannedCode>[
      for (final b in barcodes)
        if (b.rawValue != null && b.rawValue!.trim().isNotEmpty)
          ScannedCode(b.format.name, b.rawValue!.trim()),
    ];

    return OcrResult(
      text.text,
      text.blocks.map((b) => b.text).toList(),
      codes,
    );
  }

  Future<void> dispose() async {
    await _recognizer.close();
    await _barcodes.close();
  }
}