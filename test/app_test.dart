import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agrosonar_app/api.dart';
import 'package:agrosonar_app/main.dart';

void main() {
  test('Entrada brasileira preserva decimais e rejeita formatos ambíguos', () {
    expect(numero('125,500', 3), 125.5);
    expect(numero('1.90', 2), 1.9);
    expect(numero(' 5000 ', 3), 5000);
    for (final s in ['1.000,50', '1,000.50', '-1', '0', 'NaN', '1e3', '']) {
      expect(numero(s, 3), isNull, reason: s);
    }
    expect(numero('1,901', 2), isNull);
  });
  test('Valores financeiros da API são exibidos em centavos', () {
    expect(reais(950000), 'R\$ 9.500,00');
    expect(reais(9500), 'R\$ 95,00');
    expect(reais(959500), 'R\$ 9.595,00');
    expect(reais(1), 'R\$ 0,01');
    expect(reais(0), 'R\$ 0,00');
  });
  testWidgets('Login funciona em tela estreita e impede envio vazio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AgroSonarApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final password = tester.widgetList<TextField>(find.byType(TextField)).last;
    expect(password.obscureText, isTrue);
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe seu e-mail e sua senha.'), findsOneWidget);
    final email = tester.widgetList<TextField>(find.byType(TextField)).first;
    expect(email.focusNode!.hasFocus, isTrue);
    expect(email.decoration!.errorText, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
