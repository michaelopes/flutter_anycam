import 'dart:typed_data';

import 'package:flutter_anycam/flutter_anycam.dart';

/// Injects a frame into the same EventChannel path native cameras use.
///
/// Use [jpegBytes] for TF widgets (`FlutterAnycamTfWidget`): registers a native
/// TF frame via [FlutterAnycamTfFrame.fromJpeg], then dispatches it.
/// Use [frameMap] for standard widgets (`FlutterAnycamWidget`): NV21/I420 map
/// matching the native `onVideoFrameReceived` payload.
class FlutterAnycamFrameInjector {
  FlutterAnycamFrameInjector._();

  /// Dispatches [frameMap] or a TF frame built from [jpegBytes] to [viewId].
  ///
  /// Exactly one of [jpegBytes] or [frameMap] must be set.
  /// Returns `false` when [jpegBytes] is set and native registration fails.
  static Future<bool> injectFrame({
    required int viewId,
    Uint8List? jpegBytes,
    Map<String, Object?>? frameMap,
    String method = 'onVideoFrameReceived',
  }) async {
    final hasJpeg = jpegBytes != null;
    final hasMap = frameMap != null;
    if (hasJpeg == hasMap) {
      throw ArgumentError(
        'Provide exactly one of jpegBytes or frameMap',
      );
    }

    late final Map<String, Object?> data;
    if (hasJpeg) {
      final frame = await FlutterAnycamTfFrame.fromJpeg(jpegBytes!);
      if (frame == null) return false;
      data = Map<String, Object?>.from(frame.toMap());
    } else {
      data = Map<String, Object?>.from(frameMap!);
    }

    final platform = FlutterAnycamPlatform.instance;
    if (platform is! MethodChannelFlutterAnycam) {
      throw StateError(
        'FlutterAnycam.injectFrame requires MethodChannelFlutterAnycam',
      );
    }
    platform.dispatchEvent(<String, Object?>{
      'viewId': viewId,
      'method': method,
      'data': data,
    });
    return true;
  }
}
