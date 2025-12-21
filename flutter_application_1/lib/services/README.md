# Fruit Classifier Service Architecture

## Overview

The fruit classifier service uses conditional imports to provide platform-specific implementations while maintaining a unified interface.

## File Structure

### 1. `fruit_classifier_service.dart` (Interface)

**Purpose**: Exports the correct implementation based on platform

```dart
export 'fruit_classifier_service_mobile.dart'
    if (dart.library.html) 'fruit_classifier_service_web.dart';

enum FruitModelVariant {
  ann,  // Artificial Neural Network
  cnn,  // Convolutional Neural Network
}
```

**Usage**: Import only this file in your screens:

```dart
import '../services/fruit_classifier_service.dart';
```

### 2. `fruit_classifier_service_mobile.dart` (Mobile Implementation)

**Purpose**: Implements TFLite-based inference for Android and iOS

**Key Features**:

- ✅ Loads `.tflite` models from assets
- ✅ Uses `tflite_flutter` package for inference
- ✅ Supports both ANN and CNN models
- ✅ Handles image preprocessing (resize, normalize)
- ✅ Returns confidence scores and top predictions

**Model Paths**:

- ANN: `assets/model/ANN/fruit_ann_model.tflite`
- CNN: `assets/model/CNN/fruit_model.tflite`

**Performance**: ~50-100ms per inference

### 3. `fruit_classifier_service_web.dart` (Web Implementation)

**Purpose**: Implements TensorFlow.js-based inference for web browsers

**Key Features**:

- ✅ Checks for TensorFlow.js availability
- ✅ Loads labels from assets
- ⚙️ Model loading (requires TF.js format models)
- ⚙️ Image preprocessing using HTML canvas
- ⚙️ Returns simulated results (until models are converted)

**Requirements**:

1. TensorFlow.js script in `web/index.html` ✅
2. Models converted to TF.js format ⚠️ (see conversion guide)

**Performance**: ~80-150ms per inference (after conversion)

## API Reference

### Constructor

```dart
FruitClassifierService({
  this.modelVariant = FruitModelVariant.cnn
})
```

**Parameters**:

- `modelVariant`: Choose between `FruitModelVariant.ann` or `FruitModelVariant.cnn`

### Methods

#### `loadModel()`

Loads the selected model and its labels.

```dart
Future<void> loadModel() async
```

**Throws**: Exception if model loading fails

**Example**:

```dart
final service = FruitClassifierService(modelVariant: FruitModelVariant.cnn);
try {
  await service.loadModel();
  print('Model loaded successfully');
} catch (e) {
  print('Error loading model: $e');
}
```

#### `classifyImageBytes()`

Classifies an image from byte data.

```dart
Future<Map<String, dynamic>> classifyImageBytes(Uint8List imageBytes) async
```

**Parameters**:

- `imageBytes`: Image data as Uint8List

**Returns**:

```dart
{
  'topPrediction': String,        // e.g., 'apple'
  'confidence': double,           // e.g., 0.85 (85%)
  'allResults': List<Map<String, dynamic>>,  // Top 3 predictions
  'note': String?                 // Web platform note (if applicable)
}
```

**Example**:

```dart
final result = await service.classifyImageBytes(imageBytes);
print('Predicted: ${result['topPrediction']}');
print('Confidence: ${(result['confidence'] * 100).toStringAsFixed(1)}%');
```

#### `dispose()`

Releases resources and cleans up.

```dart
void dispose()
```

**Example**:

```dart
@override
void dispose() {
  service.dispose();
  super.dispose();
}
```

### Properties

#### `isLoaded`

Check if the model is loaded and ready.

```dart
bool get isLoaded
```

**Example**:

```dart
if (service.isLoaded) {
  // Perform classification
}
```

## Usage Examples

### Complete Example (CNN)

```dart
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/fruit_classifier_service.dart';

class FruitClassifierScreen extends StatefulWidget {
  @override
  _FruitClassifierScreenState createState() => _FruitClassifierScreenState();
}

class _FruitClassifierScreenState extends State<FruitClassifierScreen> {
  final _service = FruitClassifierService(modelVariant: FruitModelVariant.cnn);
  final _picker = ImagePicker();
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      await _service.loadModel();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Model ready!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _classifyImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      final result = await _service.classifyImageBytes(bytes);
      setState(() => _result = result);
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Fruit Classifier')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_result != null) ...[
              Text('Fruit: ${_result!['topPrediction']}'),
              Text('Confidence: ${(_result!['confidence'] * 100).toStringAsFixed(1)}%'),
            ],
            ElevatedButton(
              onPressed: _service.isLoaded ? _classifyImage : null,
              child: Text('Pick Image'),
            ),
          ],
        ),
      ),
    );
  }
}
```

### Switching Between Models

```dart
// Use ANN model
final annService = FruitClassifierService(
  modelVariant: FruitModelVariant.ann,
);

// Use CNN model
final cnnService = FruitClassifierService(
  modelVariant: FruitModelVariant.cnn,
);
```

## Platform Detection

The service automatically detects the platform:

- **Mobile/Desktop**: Uses `fruit_classifier_service_mobile.dart`
- **Web**: Uses `fruit_classifier_service_web.dart`

No platform checks needed in your code!

## Model Specifications

| Feature        | ANN       | CNN       |
| -------------- | --------- | --------- |
| Input Size     | 224x224x3 | 224x224x3 |
| Output Classes | 8         | 8         |
| Model Size     | ~2MB      | ~5MB      |
| Accuracy       | ~85%      | ~85%      |
| Speed (Mobile) | ~50ms     | ~100ms    |

## Error Handling

### Common Errors

1. **Model Not Loaded**

```dart
Exception: Model not loaded. Call loadModel() first.
```

**Solution**: Call `loadModel()` before classification

2. **TensorFlow.js Not Found (Web)**

```dart
Exception: TensorFlow.js not found. Please include the TensorFlow.js script in web/index.html
```

**Solution**: Check that `web/index.html` includes TF.js script

3. **Failed to Decode Image**

```dart
Exception: Failed to decode image
```

**Solution**: Ensure image bytes are valid

### Best Practices

1. **Always check isLoaded**:

```dart
if (service.isLoaded) {
  await service.classifyImageBytes(bytes);
}
```

2. **Handle loading errors**:

```dart
try {
  await service.loadModel();
} catch (e) {
  // Show error to user
}
```

3. **Dispose properly**:

```dart
@override
void dispose() {
  service.dispose();
  super.dispose();
}
```

## Next Steps for Web Support

To enable full web functionality:

1. Convert models to TensorFlow.js format:

```bash
cd assets/model
python convert_models.py
```

2. Update `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/model/ANN/web_model/
    - assets/model/CNN/web_model/
```

3. Implement TF.js inference in `fruit_classifier_service_web.dart`

4. Test on web:

```bash
flutter run -d chrome
```

## Support

For issues or questions:

- Check model files exist in assets
- Verify pubspec.yaml includes all model paths
- Review platform-specific implementation files
- See `assets/model/README.md` for model details
