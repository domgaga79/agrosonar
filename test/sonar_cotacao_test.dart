import 'package:agrosonar_app/api.dart';
import 'package:agrosonar_app/main.dart';
import 'package:agrosonar_app/sonar_grafico.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiSonarTeste extends Api {
  final consultasPedidos = <String>[];
  final pedidos = <Map<String, dynamic>>[];
  final cotacoes = <Map<String, String>>[];

  @override
  Future<dynamic> call(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = Uri.parse(path);
    switch ((method, uri.path)) {
      case ('POST', '/api/v1/auth/login'):
        return {'accessToken': 'sessao-teste'};
      case ('POST', '/api/v1/pedidos'):
        pedidos.add(body!);
        if (pedidos.length == 1) throw ApiError('Tente novamente.');
        return {'id': body['id']};
      case ('GET', '/api/v1/pedidos'):
        consultasPedidos.add(uri.queryParameters['recebidos']!);
        return [];
      case ('GET', '/api/v1/auth/me'):
        return {'nome': 'Comprador de teste'};
      case ('GET', '/api/v1/organizacoes'):
        return [];
      case ('GET', '/api/v1/ofertas'):
        return [
          {
            'id': 'oferta-teste',
            'produto': '[DEMO] Banana',
            'organizacao': 'Demonstração',
            'municipio': 'Serra do Ramalho/BA',
            'quantidade': 25,
            'unidade': 'kg',
            'precoCentavos': 267,
            'permiteRetirada': true,
            'permiteEntrega': true,
          },
        ];
      case ('GET', '/api/v1/ofertas/oferta-teste/cotacao'):
        cotacoes.add(uri.queryParameters);
        if (uri.queryParameters['quantidade'] == '5.0') {
          return {
            'disponivel': false,
            'motivo': 'pedido_minimo',
            'pedidoMinimoCentavos': 2000,
          };
        }
        return {
          'disponivel': true,
          'mercadoriaCentavos': 2136,
          'freteCentavos': 800,
          'totalCentavos': 2936,
        };
      default:
        throw StateError('Requisição inesperada: $method $path');
    }
  }
}

Future<void> entrar(
  WidgetTester tester,
  ApiSonarTeste api, {
  Size tela = const Size(390, 844),
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  WidgetController.hitTestWarningShouldBeFatal = true;
  rootBundle.evict('assets/municipios.tsv');
  addTearDown(() => rootBundle.evict('assets/municipios.tsv'));
  addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
  final mensageiro = tester.binding.defaultBinaryMessenger;
  mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
    if (const StringCodec().decodeMessage(mensagem) !=
        'assets/municipios.tsv') {
      return mensageiro.delegate.send('flutter/assets', mensagem);
    }
    return const StringCodec().encodeMessage(
      'Bom Jesus da Lapa/BA\t-13.25\t-43.42\n'
      'Serra do Ramalho/BA\t-13.55\t-43.62',
    );
  });
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(AgroSonarApp(api: api));
  await tester.pumpAndSettle();

  await tester.enterText(campo('E-mail'), 'teste@example.invalid');
  await tester.enterText(campo('Senha'), 'senha-de-teste');
  await tocar(tester, find.text('Entrar'));
  expect(find.text('Explorar'), findsWidgets);
}

Future<void> tocar(WidgetTester tester, Finder campo) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 300));
  await Scrollable.ensureVisible(tester.element(campo), alignment: .5);
  await tester.pump();
  await tester.tap(campo);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Finder campo(String rotulo) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == rotulo,
);

void main() {
  testWidgets('Guia do Sonar permite avançar, voltar e concluir', (
    tester,
  ) async {
    await entrar(tester, ApiSonarTeste());
    await tocar(tester, find.byTooltip('Como usar o Sonar'));
    expect(find.text('Escolha a origem'), findsOneWidget);
    await tocar(tester, find.text('Avançar'));
    expect(find.text('Defina o alcance'), findsOneWidget);
    await tocar(tester, find.text('Voltar'));
    expect(find.text('Etapa 1 de 3'), findsOneWidget);
    await tocar(tester, find.text('Avançar'));
    await tocar(tester, find.text('Avançar'));
    expect(find.text('Abra uma oferta'), findsOneWidget);
    await tocar(tester, find.text('Concluir'));
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Vender, simular, organizações e explorar em tela estreita', (
    tester,
  ) async {
    await entrar(tester, ApiSonarTeste(), tela: const Size(360, 640));

    await tocar(tester, find.text('Vender'));
    expect(find.text('Minhas ofertas'), findsOneWidget);
    await tocar(tester, find.text('Simular venda'));
    expect(campo('Quantidade (kg)'), findsOneWidget);
    expect(find.text('Calcular no servidor'), findsOneWidget);

    await tocar(tester, find.text('Voltar para ofertas'));
    expect(find.text('Minhas ofertas'), findsOneWidget);
    expect(find.text('Calcular no servidor'), findsNothing);
    await tocar(tester, find.text('Organizações'));
    expect(find.text('Seu espaço no campo'), findsOneWidget);
    await tocar(tester, find.text('Explorar'));
    expect(find.text('Encontre ofertas perto de você'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A aba Pedidos alterna entre enviados e recebidos', (
    tester,
  ) async {
    final api = ApiSonarTeste();
    await entrar(tester, api, tela: const Size(360, 640));
    await tocar(tester, find.text('Pedidos'));
    expect(find.text('Meus pedidos'), findsOneWidget);
    await tocar(tester, find.text('Recebidos'));
    expect(api.consultasPedidos, ['false', 'true']);
    expect(find.text('Nenhum pedido por aqui ainda.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Explorar alterna radar e lista e abre a cotação de uma oferta', (
    tester,
  ) async {
    final api = ApiSonarTeste();
    await entrar(tester, api);

    expect(
      tester.getBottomLeft(find.text('Usar minha localização')).dy,
      lessThan(tester.getTopLeft(campo('Produto (opcional)')).dy),
    );
    await tester.ensureVisible(campo('Município de origem / UF'));
    await tester.enterText(
      campo('Município de origem / UF'),
      'Bom Jesus da Lapa/BA',
    );
    await tocar(tester, find.byTooltip('Buscar ofertas'));
    expect(find.textContaining('Nenhuma oferta em até 20 km'), findsOneWidget);
    final controle = find.byType(Slider);
    await tester.ensureVisible(controle);
    expect(
      tester.getTopLeft(controle).dy,
      greaterThan(tester.getBottomLeft(find.byType(SonarGrafico)).dy),
    );
    expect(tester.widget<Slider>(controle).divisions, 9);
    tester.widget<Slider>(controle).onChanged!(50);
    await tester.pump();
    final contagem = find.text('1 oferta em até 50 km');
    expect(contagem, findsOneWidget);
    expect(find.byType(SonarGrafico), findsOneWidget);
    await tocar(tester, find.text('Lista'));
    expect(find.byType(SonarGrafico), findsNothing);
    expect(contagem, findsOneWidget);
    await tocar(tester, find.text('Radar'));
    expect(find.byType(SonarGrafico), findsOneWidget);
    expect(contagem, findsOneWidget);

    await tocar(tester, find.text('Ver oferta'));
    expect(find.text('Detalhes da oferta'), findsOneWidget);
    await tocar(tester, find.text('Cotar entrega ou retirada'));
    expect(find.text('Cotação'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(campo('Município de entrega / UF'))
          .controller!
          .text,
      'Bom Jesus da Lapa/BA',
    );

    final quantidade = campo('Quantidade (kg)');
    final calcular = find.text('Calcular cotação');
    await tester.ensureVisible(quantidade);
    await tester.enterText(quantidade, '');
    await tocar(tester, calcular);
    expect(find.text('Informe uma quantidade válida.'), findsOneWidget);
    expect(tester.widget<TextField>(quantidade).focusNode!.hasFocus, isTrue);
    expect(api.cotacoes, isEmpty);

    await tester.ensureVisible(quantidade);
    await tester.enterText(quantidade, '5');
    await tocar(tester, calcular);
    expect(find.textContaining('valor mínimo de R\$ 20,00'), findsOneWidget);
    await tester.ensureVisible(quantidade);
    await tester.enterText(quantidade, '8');
    await tocar(tester, calcular);
    expect(find.text('R\$ 21,36'), findsOneWidget);
    expect(find.text('R\$ 8,00'), findsOneWidget);
    expect(find.text('R\$ 29,36'), findsOneWidget);
    await tocar(tester, find.text('Solicitar pedido'));
    expect(find.text('Tente novamente.'), findsOneWidget);
    await tocar(tester, find.text('Solicitar pedido'));
    expect(find.textContaining('Pedido enviado.'), findsOneWidget);
    expect(api.pedidos, hasLength(2));
    expect(api.pedidos.first, api.pedidos.last);
    expect(api.pedidos.last['quantidade'], 8);
    expect(api.pedidos.last['freteCentavos'], 800);

    expect(api.cotacoes, [
      {
        'quantidade': '5.0',
        'modalidade': 'entrega',
        'municipio': 'Bom Jesus da Lapa/BA',
      },
      {
        'quantidade': '8.0',
        'modalidade': 'entrega',
        'municipio': 'Bom Jesus da Lapa/BA',
      },
    ]);
    expect(tester.takeException(), isNull);
  });

  for (final concedida in [true, false]) {
    testWidgets(
      concedida
          ? 'Sonar usa o GPS e abre uma oferta ao tocar no ponto do radar'
          : 'Sonar permite escolher cidade quando a permissão de GPS é negada',
      (tester) async {
        final chamadas = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          (chamada) async {
            chamadas.add(chamada.method);
            return switch (chamada.method) {
              'isLocationServiceEnabled' => true,
              'checkPermission' => 0,
              'requestPermission' => concedida ? 2 : 0,
              'getCurrentPosition' => {'latitude': -13.55, 'longitude': -43.62},
              _ => throw StateError('Chamada inesperada: ${chamada.method}'),
            };
          },
        );
        await entrar(tester, ApiSonarTeste());
        await tocar(tester, find.text('Usar minha localização'));

        expect(chamadas, [
          'isLocationServiceEnabled',
          'checkPermission',
          'requestPermission',
          if (concedida) 'getCurrentPosition',
        ]);
        if (concedida) {
          expect(find.text('Localização atual selecionada'), findsOneWidget);
        } else {
          expect(
            find.text(
              'Permita a localização nas configurações do Android ou escolha uma cidade.',
            ),
            findsOneWidget,
          );
          await tocar(tester, find.text('Cidades da região'));
          expect(find.text('Escolher cidade'), findsOneWidget);
          await tocar(tester, find.text('Serra do Ramalho/BA'));
        }
        expect(find.text('1 oferta em até 20 km'), findsOneWidget);
        expect(find.textContaining('0,0 km da origem'), findsOneWidget);
        if (concedida) {
          await tocar(tester, find.byType(SonarGrafico));
          expect(find.text('Detalhes da oferta'), findsOneWidget);
          expect(find.text('Banana'), findsOneWidget);
          expect(find.text('Oferta demonstrativa'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
