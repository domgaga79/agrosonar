import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiError implements Exception {
  final String message;
  final int? status;
  ApiError(this.message, [this.status]);
  @override
  String toString() => message;
}

class Api {
  final String base;
  String? token;
  Api({
    this.base = const String.fromEnvironment(
      'API_URL',
      defaultValue: 'https://api.agroradar.org',
    ),
  });

  Future<dynamic> call(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    var uri = Uri.parse('$base$path');
    final localDebug =
        kDebugMode &&
        uri.scheme == 'http' &&
        ['10.0.2.2', '127.0.0.1', 'localhost'].contains(uri.host);
    if (uri.scheme != 'https' && !localDebug) {
      // Se o site está em HTTPS, atualiza a URL HTTP da API oficial para HTTPS.
      // Isso evita bloquear a chamada antes de chegar ao servidor quando API_URL
      // foi compilada com http por engano.
      final paginaSegura = kIsWeb && Uri.base.scheme == 'https';
      final apiOficial = uri.host == 'api.agroradar.org';
      if (paginaSegura && apiOficial && uri.scheme == 'http') {
        uri = uri.replace(scheme: 'https');
      } else {
        throw ApiError('A conexão requer HTTPS fora do teste local.');
      }
    }
    final client = http.Client();
    try {
      return await (() async {
        final request = http.Request(method, uri)
          ..headers['content-type'] = 'application/json';
        if (token != null) {
          request.headers['authorization'] = 'Bearer $token';
        }
        if (body != null) request.body = jsonEncode(body);

        final response = await client.send(request);
        final text = await response.stream.bytesToString();
        dynamic data;
        try {
          data = text.isEmpty ? null : jsonDecode(text);
        } catch (_) {
          data = null;
        }
        if (response.statusCode >= 200 && response.statusCode < 300)
          return data;
        final status = response.statusCode;
        if (status == 401)
          throw ApiError(
            token == null
                ? 'E-mail ou senha inválidos.'
                : 'Sessão encerrada. Entre novamente.',
            status,
          );
        if (status == 429)
          throw ApiError('Muitas tentativas. Aguarde um minuto.', status);
        if (status == 404)
          throw ApiError(
            'Organização indisponível ou acesso não autorizado.',
            status,
          );
        if (data is Map && data['erro'] is String)
          throw ApiError(data['erro'] as String, status);
        throw ApiError('Não foi possível concluir. Código $status.', status);
      })().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw ApiError(
        'A conexão demorou. Confira sua internet e tente novamente.',
      );
    } on http.ClientException catch (e) {
      if (kDebugMode) debugPrint('Falha HTTP em $uri: $e');
      throw ApiError(
        'Sem conexão com o servidor. Confira sua internet e tente novamente.',
      );
    } finally {
      client.close();
    }
  }
}

String reais(int cents) {
  final whole = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'R\$ $whole,${(cents % 100).toString().padLeft(2, '0')}';
}

double? numero(String raw, int decimals) {
  final value = raw.trim();
  if (!RegExp('^[0-9]+([,.][0-9]{1,$decimals})?\$').hasMatch(value))
    return null;
  final n = double.tryParse(value.replaceAll(',', '.'));
  return n != null && n.isFinite && n > 0 ? n : null;
}
