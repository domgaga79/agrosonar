import 'package:flutter/material.dart';

import 'api.dart';
import 'aviso_status.dart';

class PaginaPedidos extends StatefulWidget {
  const PaginaPedidos({
    super.key,
    required this.api,
    required this.aoExpirarSessao,
  });

  final Api api;
  final VoidCallback aoExpirarSessao;

  @override
  State<PaginaPedidos> createState() => _PaginaPedidosState();
}

class _PaginaPedidosState extends State<PaginaPedidos> {
  List<Map<String, dynamic>> _pedidos = [];
  bool _ocupado = true;
  bool _recebidos = false;
  String? _erro;

  String get _caminho => '/api/v1/pedidos?recebidos=${_recebidos}';

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar({String? aceitar}) async {
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      if (aceitar != null) {
        await widget.api.call('POST', '/api/v1/pedidos/$aceitar/aceitar');
      }
      final resposta = await widget.api.call('GET', _caminho) as List;
      if (!mounted) return;
      _pedidos = resposta.cast<Map<String, dynamic>>();
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.status == 401 && widget.api.token != null) {
        widget.aoExpirarSessao();
        return;
      }
      _erro = e.status == 404
          ? 'Pedidos indisponíveis neste servidor.'
          : e.message;
    } catch (_) {
      if (mounted)
        _erro = 'Não foi possível atualizar os pedidos. Tente novamente.';
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _confirmar(Map<String, dynamic> pedido) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aceitar pedido?'),
        content: Text(
          'O aceite reserva ${pedido['quantidade']} ${pedido['unidade']} do estoque disponível.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aceitar e reservar'),
          ),
        ],
      ),
    );
    if (mounted && confirmou == true)
      await _carregar(aceitar: pedido['id'] as String);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Seus pedidos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Atualizar pedidos',
              onPressed: _ocupado ? null : () => _carregar(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Meus pedidos')),
            ButtonSegment(value: true, label: Text('Recebidos')),
          ],
          selected: {_recebidos},
          onSelectionChanged: _ocupado
              ? null
              : (selecao) {
                  if (_recebidos == selecao.single) return;
                  _recebidos = selecao.single;
                  _pedidos = [];
                  _carregar();
                },
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_ocupado) const LinearProgressIndicator(),
            if (_erro case final erro?)
              AvisoStatus(texto: erro, status: StatusAviso.erro),
            if (!_ocupado && _erro == null && _pedidos.isEmpty)
              const Text('Nenhum pedido por aqui ainda.'),
            for (final pedido in _pedidos)
              Card.outlined(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        pedido['produto'] as String,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        (_recebidos
                                ? pedido['comprador']
                                : pedido['organizacao'])
                            as String,
                      ),
                      Text(
                        '${pedido['quantidade']} ${pedido['unidade']} · ${pedido['modalidade']} em ${pedido['municipio']}',
                      ),
                      Text(
                        'Mercadoria ${reais(pedido['mercadoriaCentavos'] as int)} · Frete ${reais(pedido['freteCentavos'] as int)}',
                      ),
                      Text('Total ${reais(pedido['totalCentavos'] as int)}'),
                      const SizedBox(height: 10),
                      AvisoStatus(
                        texto: pedido['aceito'] == true
                            ? 'Aceito · estoque reservado'
                            : 'Aguardando aceite do produtor',
                        status: pedido['aceito'] == true
                            ? StatusAviso.sucesso
                            : StatusAviso.informacao,
                      ),
                      if (_recebidos && pedido['aceito'] != true) ...[
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: _ocupado ? null : () => _confirmar(pedido),
                          child: const Text('Aceitar pedido'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
