// TensorFlow.js bridge used by lib/services/fruit_classifier_service_web.dart
// Exposes:
// - tfFruitLoadModel(modelUrl, labelsUrl)
// - tfFruitClassifyImageBytes(imageBytes)

let _tfFruitModel = null;
let _tfFruitLabels = null;

async function _fetchText(url) {
	const res = await fetch(url);
	if (!res.ok) {
		throw new Error(`Failed to fetch ${url}: ${res.status} ${res.statusText}`);
	}
	return await res.text();
}

function _parseLabels(text) {
	return text
		.split(/\r?\n/)
		.map((l) => l.trim())
		.filter((l) => l.length > 0);
}

function _topK(probabilities, labels, k) {
	const indexed = probabilities.map((p, i) => ({
		i,
		p: Number(p),
		label: labels[i] ?? `Class_${i}`,
	}));
	indexed.sort((a, b) => b.p - a.p);
	return indexed.slice(0, k).map((x) => ({ label: x.label, confidence: x.p }));
}

async function tfFruitLoadModel(modelUrl, labelsUrl) {
	if (typeof tf === 'undefined') {
		throw new Error('TensorFlow.js not loaded (tf is undefined).');
	}
	_tfFruitModel = await tf.loadLayersModel(modelUrl);
	const labelsText = await _fetchText(labelsUrl);
	_tfFruitLabels = _parseLabels(labelsText);
	return true;
}

async function _decodeImageFromBytes(imageBytes) {
	// imageBytes may be a Uint8Array, ArrayBuffer, or a Dart-proxied object.
	let bytes = imageBytes;
	if (bytes && bytes.buffer && bytes.byteLength !== undefined) {
		// Uint8Array-like
		bytes = bytes;
	} else if (bytes instanceof ArrayBuffer) {
		bytes = new Uint8Array(bytes);
	} else {
		// Try best-effort conversion
		bytes = new Uint8Array(imageBytes);
	}

	const blob = new Blob([bytes], { type: 'image/jpeg' });
	const bitmap = await createImageBitmap(blob);
	return bitmap;
}

function _buildInputTensorFromBitmap(bitmap) {
	const inputShape = _tfFruitModel.inputs?.[0]?.shape;
	// Common CNN shape: [null, height, width, 3]
	const is4D = Array.isArray(inputShape) && inputShape.length === 4;
	const height = is4D ? (inputShape[1] || 224) : 224;
	const width = is4D ? (inputShape[2] || 224) : 224;

	const canvas = document.createElement('canvas');
	canvas.width = width;
	canvas.height = height;
	const ctx = canvas.getContext('2d');
	ctx.drawImage(bitmap, 0, 0, width, height);

	let x = tf.browser.fromPixels(canvas); // [h,w,3] int
	x = x.toFloat().div(255.0);

	if (is4D) {
		x = x.expandDims(0); // [1,h,w,3]
	} else {
		// ANN models often take flattened vectors
		x = x.reshape([1, x.shape[0] * x.shape[1] * x.shape[2]]);
	}
	return x;
}

async function tfFruitClassifyImageBytes(imageBytes) {
	if (!_tfFruitModel) {
		throw new Error('Model not loaded. Call tfFruitLoadModel first.');
	}
	if (!_tfFruitLabels) {
		throw new Error('Labels not loaded. Call tfFruitLoadModel first.');
	}

	const bitmap = await _decodeImageFromBytes(imageBytes);
	const input = _buildInputTensorFromBitmap(bitmap);
	const logits = _tfFruitModel.predict(input);
	const probsTensor = tf.softmax(logits);
	const probs = await probsTensor.data();

	input.dispose();
	if (logits?.dispose) logits.dispose();
	probsTensor.dispose();

	const all = _topK(Array.from(probs), _tfFruitLabels, 3);
	return {
		topPrediction: all[0]?.label ?? null,
		confidence: all[0]?.confidence ?? 0,
		allResults: all,
	};
}

// Make sure functions are accessible from Dart via window.
window.tfFruitLoadModel = tfFruitLoadModel;
window.tfFruitClassifyImageBytes = tfFruitClassifyImageBytes;

