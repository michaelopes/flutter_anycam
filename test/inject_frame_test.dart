import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_anycam/flutter_anycam.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_native.dart';

final _camera = FlutterAnycamCameraSelector(
  id: '0',
  name: 'back',
  lensFacing: FlutterAnycamLensFacing.back,
  sensorOrientation: 90,
);

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 400, height: 300, child: child)),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final native = FakeNative.I;

  setUpAll(() async {
    native.install();
    FlutterAnycamPlatform.instance;
    await Future<void>.delayed(Duration.zero);
  });

  setUp(native.reset);

  testWidgets('injectFrame with frameMap reaches standard onFrame',
      (tester) async {
    final frames = <FlutterAnycamFrame>[];
    await tester.pumpWidget(_host(FlutterAnycamWidget(
      camera: _camera,
      viewId: 11,
      onFrame: frames.add,
    )));
    await tester.pump();

    final ok = await FlutterAnycam.injectFrame(
      viewId: 11,
      frameMap: {
        'width': 2,
        'height': 2,
        'rotation': 0,
        'format': 'nv21',
        'bytes': Uint8List(6),
      },
    );
    await tester.pump();

    expect(ok, isTrue);
    expect(frames, hasLength(1));
    expect(frames.single.width, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('injectFrame with jpegBytes reaches TF onFrame', (tester) async {
    final frames = <FlutterAnycamTfFrame>[];
    await tester.pumpWidget(_host(FlutterAnycamTfWidget(
      camera: _camera,
      viewId: 12,
      onFrame: (frame) async {
        frames.add(frame);
        await frame.close();
      },
    )));
    await tester.pump();

    final ok = await FlutterAnycam.injectFrame(
      viewId: 12,
      jpegBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
    );
    await tester.pump();
    await tester.pump();

    expect(ok, isTrue);
    expect(frames, hasLength(1));
    expect(frames.single.id, startsWith('jpeg-'));
    expect(frames.single.width, 320);
    expect(native.callsOf('registerTfFrameFromJpeg'), hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  test('injectFrame rejects both or neither payload', () {
    expect(
      () => FlutterAnycam.injectFrame(viewId: 1),
      throwsArgumentError,
    );
    expect(
      () => FlutterAnycam.injectFrame(
        viewId: 1,
        jpegBytes: Uint8List(1),
        frameMap: const {'width': 1},
      ),
      throwsArgumentError,
    );
  });
}
