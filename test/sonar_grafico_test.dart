import 'package:agrosonar_app/sonar_grafico.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Pontos coincidentes abrem o grupo de ofertas', (tester) async {
    final semantica = tester.ensureSemantics();
    final grupos = <List<int>>[];
    final ofertas = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: SizedBox(
              width: 320,
              child: SonarGrafico(
                raioKm: 50,
                pontos: const [Offset.zero, Offset(0, 40), Offset.zero],
                cidades: const [],
                rotulosOfertas: const ['Banana', 'Melancia', 'Abóbora'],
                aoTocarOferta: ofertas.add,
                aoTocarGrupo: grupos.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final grafico = find.byType(SonarGrafico);
    final centro = tester.getCenter(grafico);

    expect(find.bySemanticsLabel('2 ofertas neste ponto'), findsOneWidget);
    await tester.tapAt(centro + const Offset(70, 0));
    expect(grupos, isEmpty);
    expect(ofertas, isEmpty);

    await tester.tapAt(centro);
    expect(grupos, [
      [0, 2],
    ]);

    final melancia = find.bySemanticsLabel('Melancia');
    expect(melancia, findsOneWidget);
    expect(tester.getCenter(melancia).dy, lessThan(centro.dy));
    tester.semantics.tap(find.semantics.byLabel('Melancia'));
    expect(ofertas, [1]);
    semantica.dispose();
  });
}
