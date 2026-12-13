import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../application/hymn_ocr_formatter.dart';
import '../domain/hymn_ocr_result.dart';

/// Abstraction for extracting hymn lyrics from an image source.
abstract interface class HymnOcrService {
  /// Prompts the user to pick or capture an image from [source] and runs OCR.
  ///
  /// Returns `null` when the user cancels the image picker.
  Future<HymnOcrResult?> scanFromSource(HymnScanSource source);
}

/// On-device ML Kit implementation of [HymnOcrService] for iOS and Android.
class MlKitHymnOcrService implements HymnOcrService {
  /// Creates an [MlKitHymnOcrService].
  MlKitHymnOcrService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<HymnOcrResult?> scanFromSource(HymnScanSource source) async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) {
      return const HymnOcrResult.error(
        status: HymnOcrStatus.unsupportedPlatform,
        errorMessage:
            'Photo-to-text scanning is only supported on iOS and Android devices.',
      );
    }

    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source == HymnScanSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
      );
      if (picked == null) {
        return null;
      }

      final TextRecognizer recognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      try {
        final InputImage inputImage = InputImage.fromFilePath(picked.path);
        final RecognizedText recognized = await recognizer.processImage(
          inputImage,
        );
        final String reconstructed = _extractLayoutText(recognized);
        return formatRecognizedHymnText(
          reconstructed.isEmpty ? recognized.text : reconstructed,
        );
      } finally {
        await recognizer.close();
      }
    } on PlatformException catch (error) {
      final String code = error.code.toLowerCase();
      final String message = (error.message ?? '').toLowerCase();
      if (code.contains('denied') ||
          code.contains('permission') ||
          message.contains('denied') ||
          message.contains('permission')) {
        return const HymnOcrResult.error(
          status: HymnOcrStatus.permissionDenied,
          errorMessage:
              'Camera or photo library access was denied. Enable permissions in device Settings to scan hymn sheets.',
        );
      }
      return HymnOcrResult.error(
        status: HymnOcrStatus.failure,
        errorMessage: error.message ?? 'Could not scan that photo.',
      );
    } on Object {
      return const HymnOcrResult.error(
        status: HymnOcrStatus.failure,
        errorMessage: 'Unexpected error while scanning the hymn image.',
      );
    }
  }

  String _extractLayoutText(RecognizedText recognized) {
    if (recognized.blocks.isEmpty) {
      return recognized.text;
    }
    final List<OcrLayoutLine> layoutLines = <OcrLayoutLine>[];
    for (int blockIndex = 0;
        blockIndex < recognized.blocks.length;
        blockIndex++) {
      final TextBlock block = recognized.blocks[blockIndex];
      for (final TextLine line in block.lines) {
        layoutLines.add(
          OcrLayoutLine(
            text: line.text,
            boundingBox: line.boundingBox,
            blockIndex: blockIndex,
          ),
        );
      }
    }
    return reconstructTextWithLayoutBreaks(layoutLines);
  }
}
