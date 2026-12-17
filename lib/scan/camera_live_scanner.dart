import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'frame_reader.dart';
import 'live_scanner.dart';
import 'scan_log.dart';

/// Production [LiveScanner]: the back camera and on-device reading.
class CameraLiveScanner implements LiveScanner {
  final _reader = FrameReader();
  final _frames = StreamController<ScanFrame>.broadcast();
  final _clock = Stopwatch();
  CameraController? _controller;
  int _sensorOrientation = 0;
  Future<void>? _pending;
  bool _disposed = false;

  @override
  Stream<ScanFrame> get frames => _frames.stream;

  @override
  Size get previewSize {
    // The plugin reports the sensor's landscape size.
    final size = _controller!.value.previewSize!;
    return Size(size.shortestSide, size.longestSide);
  }

  @override
  Widget buildPreview() => CameraPreview(_controller!);

  @override
  Future<void> start() async {
    try {
      final back = [
        for (final c in await availableCameras())
          if (c.lensDirection == CameraLensDirection.back) c,
      ];
      if (back.isEmpty) throw StateError('No camera');
      final camera = back.firstWhere(
        (c) => c.lensType == CameraLensType.wide,
        orElse: () => back.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.nv21,
      );
      _controller = controller;
      _sensorOrientation = camera.sensorOrientation;
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      // The default is automatic, which would flash into the glass.
      await controller.setFlashMode(FlashMode.off);
      await ScanLog.open({
        'camera': '$camera',
        'preview': '${controller.value.previewSize}',
      });
      _clock.start();
      if (!_disposed) await controller.startImageStream(_onImage);
    } on CameraException catch (e) {
      if (e.code.startsWith('CameraAccess')) throw CameraDeniedException();
      rethrow;
    }
  }

  void _onImage(CameraImage image) {
    // The camera is faster than the reading: skip frames meanwhile.
    if (_pending != null || _disposed) return;
    _pending = _process(image).whenComplete(() => _pending = null);
  }

  Future<void> _process(CameraImage image) async {
    final at = _clock.elapsed;
    final plane = image.planes.first;
    final frame = RawFrame(
      bytes: plane.bytes,
      width: image.width,
      height: image.height,
      stride: plane.bytesPerRow,
      bgra: Platform.isIOS,
      rotation: Platform.isIOS ? 0 : _sensorOrientation,
    );
    try {
      final (:elements, :display) = await _reader.read(frame);
      if (ScanLog.enabled) {
        ScanLog.add({
          'ms': at.inMilliseconds,
          'took': (_clock.elapsed - at).inMilliseconds,
          'size': '${image.width}x${image.height}/${plane.bytesPerRow}',
          'located': display != null,
          'text': [
            for (final e in elements)
              [
                e.text,
                for (final v in [
                  e.box.left,
                  e.box.top,
                  e.box.right,
                  e.box.bottom,
                ])
                  v.round(),
              ],
          ],
          if (display != null) ...{
            'unit': display.frame.down.distance.round(),
            'rows': [
              for (final r in display.rows)
                {
                  'value': r.value,
                  'best': r.best,
                  'margin': double.parse(r.margin.toStringAsFixed(2)),
                  'lead': double.parse(r.lead.clamp(0, 99).toStringAsFixed(2)),
                  'reject': r.reject.name,
                },
            ],
          },
        });
      }
      if (_disposed) return;
      final luma = frame.luma;
      _frames.add(
        ScanFrame(
          at,
          Size(luma.width.toDouble(), luma.height.toDouble()),
          display,
        ),
      );
    } catch (e) {
      debugPrint('CameraLiveScanner: $e');
      ScanLog.add({'ms': at.inMilliseconds, 'error': '$e'});
    }
  }

  @override
  Future<void> setTorch(bool on) async =>
      _controller?.setFlashMode(on ? FlashMode.torch : FlashMode.off);

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final controller = _controller;
    try {
      if (controller != null && controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await controller?.dispose();
    } catch (e) {
      debugPrint('CameraLiveScanner: $e');
    }
    // The recognizer must not be closed under a frame being read.
    await _pending;
    await _reader.dispose();
    await _frames.close();
  }
}

/// Override to install in the root `ProviderScope`.
final cameraScannerOverride = liveScannerFactoryProvider.overrideWithValue(
  CameraLiveScanner.new,
);
