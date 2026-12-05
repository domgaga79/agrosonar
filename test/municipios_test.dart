import 'package:agrosonar_app/municipios.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Aceita acentos e UF e evita nomes ambíguos', () {
    final municipios = Municipios(
      'Bom Jesus da Lapa/BA\t-13.25\t-43.42\n'
      'Bom Jesus/PI\t-9.07\t-44.36\n'
      'Bom Jesus/RS\t-28.67\t-50.43',
    );
    expect(municipios.buscar('bom jesus da lapa - ba')?.latitude, -13.25);
    expect(municipios.buscar('Bom Jesus da Lapa')?.longitude, -43.42);
    expect(municipios.buscar('Bom Jesus'), isNull);
    expect(municipios.buscar('Bom Jesus/RS')?.latitude, -28.67);
  });

  test('Calcula distância em linha reta', () {
    const origem = Municipio(0, 0);
    expect(origem.distanciaKm(origem), 0);
    expect(
      origem.distanciaKm(const Municipio(0, 0.08)),
      inInclusiveRange(8.8, 9),
    );
    expect(origem.distanciaKm(const Municipio(0, 0.20)), greaterThan(20));
  });
  test('Sugestões regionais ordenadas excluem cidades além de 50 km', () {
    final municipios = Municipios(
      'Lapa/BA\t0\t0\n'
      'Águas/BA\t0\t0.25\n'
      'Distante/BA\t0\t0.6',
    );
    const origem = Municipio(0, 0.1);
    final cidades = municipios.listar('', origem: origem, limiteKm: 50);
    expect(cidades.map((c) => c.nome), ['Lapa/BA', 'Águas/BA']);
    expect(municipios.listar('aguas').single.nome, 'Águas/BA');
  });
}
