export './src/core/flutter_anycam_camera_selector.dart';
export './src/core/flutter_anycam_typedefs.dart';
export './src/core/flutter_anycam_stream_listener.dart';
export './src/core/flutter_anycam_widget.dart';
export './src/core/flutter_anycam_frame.dart';
export './src/core/flutter_anycam_frame_injector.dart';
export './src/core/flutter_anycam_size.dart';
export './src/core/flutter_anycam_crop.dart';
export './src/core/flutter_anycam_texts.dart';
export './src/channel/flutter_anycam_platform_interface.dart';
export './src/channel/flutter_anycam_method_channel.dart';
export 'src/core/flutter_anycam_camera_raw_stream.dart';
export 'src/core/flutter_anycam_mesure.dart';
export 'src/core/flutter_anycam_filter.dart';
export 'src/core/flutter_anycam_type.dart';
export 'src/core/flutter_anycam_extensions.dart';

//TENSORFLOW
export 'src/tensorflow/flutter_anycam_tf_delegate.dart';
export 'src/tensorflow/flutter_anycam_tf_frame.dart';
export 'src/tensorflow/flutter_anycam_tf_blur_roi.dart';
export 'src/tensorflow/flutter_anycam_tf_illumination_score.dart';
export 'src/tensorflow/flutter_anycam_tf_model.dart';
export 'src/tensorflow/flutter_anycam_tf_session.dart';
export 'src/tensorflow/flutter_anycam_tf_widget.dart';
export 'src/tensorflow/flutter_anycam_tf_camera_stream.dart';
export 'src/tensorflow/flutter_anycam_tf_normalize.dart';
export 'src/tensorflow/flutter_anycam_tf_inference_output.dart';
export 'src/tensorflow/flutter_anycam_tf_inference_result.dart';
export 'src/tensorflow/flutter_anycam_tf_bbox_tracker.dart';
export 'src/tensorflow/flutter_anycam_tf_tracker_options.dart';

// WEBRTC
export 'src/webrtc/flutter_anycam_webrtc_stream.dart';
export 'src/webrtc/flutter_anycam_webrtc_callbacks.dart';
export 'src/webrtc/flutter_anycam_webrtc_ice_server.dart';
export 'src/webrtc/flutter_anycam_webrtc_camera_feed.dart';
export 'src/webrtc/flutter_anycam_webrtc_i420_image.dart';

import 'dart:typed_data';

import 'src/core/flutter_anycam_camera_selector.dart';
import 'src/core/flutter_anycam_frame_injector.dart';
import 'src/core/flutter_anycam_image_conversor.dart';
import 'src/channel/flutter_anycam_platform_interface.dart';

class FlutterAnycam {
  static final frameConversor = FlutterAnycamFrameConversor();
  static Future<List<FlutterAnycamCameraSelector>> availableCameras() {
    return FlutterAnycamPlatform.instance.availableCameras();
  }

  /// Injects a fake frame as if the native camera produced it.
  ///
  /// See [FlutterAnycamFrameInjector.injectFrame].
  static Future<bool> injectFrame({
    required int viewId,
    Uint8List? jpegBytes,
    Map<String, Object?>? frameMap,
    String method = 'onVideoFrameReceived',
  }) {
    return FlutterAnycamFrameInjector.injectFrame(
      viewId: viewId,
      jpegBytes: jpegBytes,
      frameMap: frameMap,
      method: method,
    );
  }

  static Future<void> enableFlash() async {
    FlutterAnycamPlatform.instance.setFlash(true);
  }

  static Future<void> disableFlash() async {
    FlutterAnycamPlatform.instance.setFlash(false);
  }

  /// Resumes widget/TF frame delivery on every open camera.
  ///
  /// Preview and WebRTC/raw feeds stay running either way.
  static Future<void> startImageAnalysis() {
    return FlutterAnycamPlatform.instance.startImageAnalysis();
  }

  /// Pauses widget/TF frame delivery on every open camera.
  ///
  /// Preview and WebRTC/raw feeds stay running.
  static Future<void> stopImageAnalysis() {
    return FlutterAnycamPlatform.instance.stopImageAnalysis();
  }

  static Future<void> setZoom({
    required FlutterAnycamCameraSelector camera,
    double zoom = 1.0,
  }) async {
    if (camera.lensFacing == FlutterAnycamLensFacing.usb ||
        camera.lensFacing == FlutterAnycamLensFacing.back ||
        camera.lensFacing == FlutterAnycamLensFacing.front) {
      if (zoom < 1) {
        zoom = 1;
      }
      await FlutterAnycamPlatform.instance.setZoom(zoom, camera.id);
    }
  }

  static Future<void> setExposureCompensation({
    required FlutterAnycamCameraSelector camera,
    int value = 0,
  }) async {
    if (camera.lensFacing == FlutterAnycamLensFacing.back ||
        camera.lensFacing == FlutterAnycamLensFacing.front) {
      await FlutterAnycamPlatform.instance
          .setExposureCompensation(value, camera.id);
    }
  }
}
