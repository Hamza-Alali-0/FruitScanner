import 'dart:typed_data';

class FruitClassifierService {
  FruitClassifierService({this.modelVariant});

  final dynamic modelVariant;

  bool get isLoaded => false;

  Future<void> loadModel() async {
    throw UnsupportedError(
      'TFLite models only work on mobile (Android/iOS). '
      'Web support requires model conversion. '
      'Please test on mobile: flutter run -d android',
    );
  }

  Future<Map<String, dynamic>> classifyImageBytes(Uint8List imageBytes) async {
    throw UnsupportedError(
      'TFLite models only work on mobile (Android/iOS). '
      'Please test on mobile: flutter run -d android',
    );
  }

  void dispose() {}
}
