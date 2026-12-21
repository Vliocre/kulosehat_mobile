import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kulosehat/main.dart';
import 'package:kulosehat/widgets/helavio_animated_background.dart';

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Tilt Warp', 'TiltWarp.ttf'),
    ]) {
      await (FontLoader(
        font.$1,
      )..addFont(rootBundle.load('assets/fonts/${font.$2}'))).load();
    }
  });

  testWidgets('App shows animated green Helavio splash then login when signed out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    expect(find.byType(HelavioAnimatedBackground), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-app-icon')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-ball')), findsNothing);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('splash-app-icon')), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Halo, teman sehat!'), findsOneWidget);
    expect(find.text('Fast Menu'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
