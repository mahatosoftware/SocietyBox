import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/main.dart';

void main() {
  testWidgets('Shared design system widgets render cleanly in Material 3', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SbTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              SbCard(child: Text('Society Box Card')),
              SbStatusBadge(label: 'APPROVED', color: Colors.green),
              SbEmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Empty',
                message: 'Nothing here',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Society Box Card'), findsOneWidget);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text('Empty'), findsOneWidget);
  });

  testWidgets('SocietyBoxApp launches cleanly without crashing when Firebase is unconfigured', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitErrorProvider.overrideWithValue('Missing Firebase config'),
        ],
        child: const SocietyBoxApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Firebase Configuration Needed'), findsOneWidget);
  });
}
