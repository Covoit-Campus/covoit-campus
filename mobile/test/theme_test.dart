import 'package:covoit_campus/theme/app_colors.dart';
import 'package:covoit_campus/theme/app_messages.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le thème applique la palette de la CGT', () {
    final theme = AppTheme.light;

    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.error, AppColors.error);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });

  testWidgets("ErrorMessage affiche le message et l'icône", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ErrorMessage('Oups')),
      ),
    );

    expect(find.text('Oups'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });
}
