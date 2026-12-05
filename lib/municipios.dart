import 'dart:math' as math;

import 'package:flutter/services.dart';

class Municipio {
  const Municipio(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  double distanciaKm(Municipio outro) {
    const radianos = math.pi / 180;
    final lat1 = latitude * radianos;
    final lat2 = outro.latitude * radianos;
    final dLat = (lat2 - lat1) / 2;
    final dLon = (outro.longitude - longitude) * radianos / 2;
    final a =
        math.pow(math.sin(dLat), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon), 2);
    return 12742 * math.asin(math.sqrt(a.clamp(0, 1)));
  }

  double rumoPara(Municipio outro) {
    const radianos = math.pi / 180;
    final a = latitude * radianos;
    final b = outro.latitude * radianos;
    final dLon = (outro.longitude - longitude) * radianos;
    return math.atan2(
      math.sin(dLon) * math.cos(b),
      math.cos(a) * math.sin(b) - math.sin(a) * math.cos(b) * math.cos(dLon),
    );
  }
}

class Municipios {
  Municipios(String dados) {
    for (final linha in dados.trim().split('\n')) {
      final campos = linha.split('\t');
      final chave = _chave(campos[0]);
      final municipio = Municipio(
        double.parse(campos[1]),
        double.parse(campos[2]),
      );
      _porNome[chave] = municipio;
      _cidades[campos[0]] = municipio;
      final nome = chave.split('/').first;
      _porNome[nome] = _porNome.containsKey(nome) ? null : municipio;
    }
  }

  static Future<Municipios> carregar() async =>
      Municipios(await rootBundle.loadString('assets/municipios.tsv'));

  final Map<String, Municipio?> _porNome = {};

  final Map<String, Municipio> _cidades = {};

  List<({String nome, Municipio ponto, double? km})> listar(
    String filtro, {
    Municipio? origem,
    double? limiteKm,
    int limite = 30,
  }) {
    final termo = _chave(filtro);
    final resultado = [
      for (final cidade in _cidades.entries)
        if (_chave(cidade.key).contains(termo))
          (
            nome: cidade.key,
            ponto: cidade.value,
            km: origem?.distanciaKm(cidade.value),
          ),
    ]..removeWhere((c) => limiteKm != null && (c.km ?? 0) > limiteKm);
    if (origem != null) {
      resultado.sort((a, b) => a.km!.compareTo(b.km!));
    }
    return resultado.take(limite).toList();
  }

  Municipio? buscar(String texto) => _porNome[_chave(texto)];

  static String _chave(String texto) {
    var nome = texto.trim().toLowerCase();
    const acentos = {
      '[áàãâä]': 'a',
      '[éèêë]': 'e',
      '[íìîï]': 'i',
      '[óòõôö]': 'o',
      '[úùûü]': 'u',
      'ç': 'c',
    };
    for (final entrada in acentos.entries) {
      nome = nome.replaceAll(RegExp(entrada.key), entrada.value);
    }
    return nome
        .replaceFirstMapped(
          RegExp(r'\s*[/,-]\s*([a-z]{2})$'),
          (match) => '/${match[1]}',
        )
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}
