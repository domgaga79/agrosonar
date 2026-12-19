import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agrosonar_app/api.dart';
import 'package:agrosonar_app/main.dart';

class ApiSessaoTeste extends Api {
  final chamadas = <String>[];

  @override
  Future<dynamic> call(String method, String path, [Map<String, dynamic>? body]) async {
    chamadas.add('$method $path');
    expect(token, 'sessao-ficticia');
    if (method == 'GET' && path == '/api/v1/auth/me') {
      return {'nome': 'Comprador fictício'};
    }
    if (method == 'GET' && path == '/api/v1/organizacoes') return [];
    throw StateError('Requisição inesperada: $method $path');
  }
}

void main() {
  testWidgets('Restaura sessão salva sem solicitar login novamente', (tester) async {
    SharedPreferences.setMockInitialValues({
      'agrosonar.access_token': 'sessao-ficticia',
    });
    final api = ApiSessaoTeste();
    await tester.pumpWidget(AgroSonarApp(api: api));
    // The radar can animate continuously after restoring the session.
    // Advance a bounded number of frames instead of waiting for all animations.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(api.chamadas, ['GET /api/v1/auth/me', 'GET /api/v1/organizacoes']);
    expect(find.text('Entrar'), findsNothing);
    expect(find.text('Explorar'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sem sessão armazenada, mostra o formulário de login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AgroSonarApp());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Entrar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
