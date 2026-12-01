// Run: flutter test tool/export_feature_icons.dart
// Export the actual app widgets, not a re-created version of the artwork.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/helavio_feature_icon.dart';

void main() {
  testWidgets('Export four transparent 1024px menu icons', (tester) async {
    await (FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    const names = ['panduan', 'keluhan', 'pesan', 'langganan'];
    final output = Directory('exports/figma/helavio-menu-icons');
    output.createSync(recursive: true);
    final previousShadows = debugDisableShadows;
    debugDisableShadows = false;
    try {
      for (var index = 0; index < names.length; index++) {
        final key = GlobalKey();
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: RepaintBoundary(
            key: key,
            child: HelavioFeatureIcon(index: index),
          )),
        ));
        await tester.pumpAndSettle();
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        expect(boundary.size, const Size(40, 40));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 25.6);
          try {
            expect(image.width, 1024);
            expect(image.height, 1024);
            final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            expect(pixels.getUint8(3), 0, reason: 'Outside rounded tile must be transparent');
            expect(pixels.getUint8((512 * 1024 + 512) * 4 + 3), 255);
            final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
            await File('${output.path}/helavio-${names[index]}.png')
                .writeAsBytes(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
          } finally {
            image.dispose();
          }
        });
      }
    } finally {
      debugDisableShadows = previousShadows;
    }
  });
}
