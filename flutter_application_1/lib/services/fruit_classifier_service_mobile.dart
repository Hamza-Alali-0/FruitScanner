import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'fruit_classifier_service.dart';

class FruitClassifierService {
  static const String _annModelPath = 'assets/model/ANN/fruit_finetuned.tflite';
  static const String _annLabelsPath = 'assets/model/ANN/labels.txt';
  static const String _cnnModelPath = 'assets/model/CNN/fruit_model.tflite';
  static const String _cnnLabelsPath =
      'assets/model/CNN/fruit_model.keras.labels.txt';

  FruitClassifierService({this.modelVariant = FruitModelVariant.cnn});

  final FruitModelVariant modelVariant;

  Interpreter? _interpreter;
  List<String>? _labels;
  int _inputHeight = 224;
  int _inputWidth = 224;
  int _outputSize = 8; // Will be updated from model
  TensorType? _inputType;
  TensorType? _outputType;

  // Get expected input size based on model variant
  int get _expectedInputSize {
    switch (modelVariant) {
      case FruitModelVariant.ann:
        return 128; // ANN trained on 128x128
      case FruitModelVariant.cnn:
        return 224; // CNN trained on 224x224
    }
  }

  bool get isLoaded => _interpreter != null && _labels != null;

  String get _modelPath {
    switch (modelVariant) {
      case FruitModelVariant.ann:
        return _annModelPath;
      case FruitModelVariant.cnn:
        return _cnnModelPath;
    }
  }

  String get _labelsPath {
    switch (modelVariant) {
      case FruitModelVariant.ann:
        return _annLabelsPath;
      case FruitModelVariant.cnn:
        return _cnnLabelsPath;
    }
  }

  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(_modelPath);

      final inputTensor = _interpreter!.getInputTensors()[0];
      final inputShape = inputTensor.shape;
      _inputType = inputTensor.type;

      // Override with expected size to ensure correct preprocessing
      _inputHeight = _expectedInputSize;
      _inputWidth = _expectedInputSize;

      print(
        '[$modelVariant] Model loaded: ${_inputWidth}x${_inputHeight}, output: $_outputSize',
      );

      final outputTensor = _interpreter!.getOutputTensors()[0];
      final outputShape = outputTensor.shape;
      _outputType = outputTensor.type;

      if (outputShape.length >= 2) {
        _outputSize = outputShape[1];
      }

      final labelsData = await rootBundle.loadString(_labelsPath);
      _labels = labelsData
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (_labels!.length < _outputSize) {
        for (int i = _labels!.length; i < _outputSize; i++) {
          _labels!.add('Class_$i');
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> classifyImageBytes(Uint8List imageBytes) async {
    if (!isLoaded) {
      throw Exception('Model not loaded. Call loadModel() first.');
    }

    final img.Image? image = img.decodeImage(imageBytes);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    final input = _preprocessImage(image);

    dynamic output;
    if (_outputType == TensorType.uint8 || _outputType == TensorType.int8) {
      output = List.generate(1, (_) => List.filled(_outputSize, 0));
    } else {
      output = List.generate(1, (_) => List.filled(_outputSize, 0.0));
    }

    _interpreter!.run(input, output);

    final rawListDynamic = output[0] as List;
    final List<double> raw = rawListDynamic.map<double>((e) {
      if (e is num) return e.toDouble();
      return double.tryParse(e.toString()) ?? 0.0;
    }).toList();

    final double sum = raw.fold(0.0, (a, b) => a + b);
    final List<double> probabilities;
    if (sum > 0.999 && (sum - 1.0).abs() < 1e-3) {
      probabilities = raw;
    } else {
      final double maxVal = raw.reduce(math.max);
      final exps = raw.map((v) => math.exp(v - maxVal)).toList();
      final double expSum = exps.fold(0.0, (a, b) => a + b);
      probabilities = exps.map((e) => e / expSum).toList();
    }

    final results = <Map<String, dynamic>>[];
    for (int i = 0; i < probabilities.length; i++) {
      results.add({'label': _labels![i], 'confidence': probabilities[i]});
    }

    results.sort(
      (a, b) =>
          (b['confidence'] as double).compareTo(a['confidence'] as double),
    );

    return {
      'topPrediction': results[0]['label'],
      'confidence': results[0]['confidence'],
      'allResults': results.take(3).toList(),
    };
  }

  dynamic _preprocessImage(img.Image image) {
    final resizedImage = img.copyResize(
      image,
      width: _inputWidth,
      height: _inputHeight,
    );

    // Both CNN and ANN models have preprocessing layers built-in:
    // - CNN has tf.keras.applications.mobilenet_v2.preprocess_input
    // - ANN has layers.Rescaling(1./255)
    // So we provide raw [0, 255] values and let the model preprocess

    if (_inputType == TensorType.uint8 || _inputType == TensorType.int8) {
      // Integer input: provide raw uint8 values [0, 255]
      return List.generate(
        1,
        (_) => List.generate(
          _inputHeight,
          (y) => List.generate(_inputWidth, (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
          }),
        ),
      );
    }

    // Float input:
    // CNN has preprocessing layer built-in, needs [0, 255]
    // ANN's Rescaling layer might not convert properly to TFLite, so normalize manually
    if (modelVariant == FruitModelVariant.ann) {
      // ANN: manually normalize to [0, 1] since TFLite conversion may drop Rescaling layer
      return List.generate(
        1,
        (_) => List.generate(
          _inputHeight,
          (y) => List.generate(_inputWidth, (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
          }),
        ),
      );
    } else {
      // CNN: provide [0, 255] for MobileNetV2's internal preprocessing
      return List.generate(
        1,
        (_) => List.generate(
          _inputHeight,
          (y) => List.generate(_inputWidth, (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
          }),
        ),
      );
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
  }
}
