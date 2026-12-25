import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_ce/screenshot.dart';

class _DisposeTracker extends StatefulWidget {
  const _DisposeTracker({required this.onDispose});
  final VoidCallback onDispose;
  @override
  State<_DisposeTracker> createState() => _DisposeTrackerState();
}

class _DisposeTrackerState extends State<_DisposeTracker> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 50, height: 50, child: ColoredBox(color: Colors.red));
}

Future<ui.Image> _decode(List<int> bytes) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
  return (await codec.getNextFrame()).image;
}

void main() {
  testWidgets('capture returns png of the wrapped widget', (tester) async {
    final controller = ScreenshotController();
    await tester.pumpWidget(Center(
      child: Screenshot(
        controller: controller,
        child: const SizedBox(
          width: 40,
          height: 20,
          child: ColoredBox(color: Colors.blue),
        ),
      ),
    ));
    final bytes = await tester.runAsync(
      () => controller.capture(pixelRatio: 2, delay: Duration.zero),
    );
    expect(bytes, isNotNull);
    final image = (await tester.runAsync(() => _decode(bytes!)))!;
    expect(image.width, 80);
    expect(image.height, 40);
  });

  testWidgets('captureFromWidget works with widgets that read MediaQuery',
      (tester) async {
    final controller = ScreenshotController();
    final bytes = await tester.runAsync(() => controller.captureFromWidget(
          Builder(
            builder: (context) => SizedBox(
              width: MediaQuery.of(context).size.width / 10,
              height: 10,
            ),
          ),
          delay: Duration.zero,
        ));
    expect(bytes, isNotEmpty);
  });

  testWidgets('captureFromLongWidget uses the given pixel ratio',
      (tester) async {
    final controller = ScreenshotController();
    final bytes = await tester.runAsync(() => controller.captureFromLongWidget(
          const SizedBox(width: 100, height: 3000),
          pixelRatio: 2,
          delay: Duration.zero,
        ));
    final image = (await tester.runAsync(() => _decode(bytes!)))!;
    expect(image.width, 200);
    expect(image.height, 6000);
  });

  testWidgets('off-screen widgets are disposed after capture', (tester) async {
    var disposed = 0;
    await tester.runAsync(() => ScreenshotController().captureFromWidget(
          _DisposeTracker(onDispose: () => disposed++),
          delay: Duration.zero,
        ));
    expect(disposed, 1);
  });
}
