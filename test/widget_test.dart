import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keep_inventory/widgets/primary_button.dart';

void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: child));

  testWidgets('PrimaryButton muestra el texto y responde al toque',
      (WidgetTester tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrap(PrimaryButton(text: 'Guardar', onPressed: () => pressed++)),
    );

    expect(find.text('Guardar'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(pressed, 1);
  });

  testWidgets('PrimaryButton se deshabilita mientras carga',
      (WidgetTester tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrap(
        PrimaryButton(
          text: 'Guardar',
          loading: true,
          onPressed: () => pressed++,
        ),
      ),
    );

    // Mientras carga, el botón queda deshabilitado y muestra el indicador.
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(pressed, 0);
  });
}
