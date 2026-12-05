import 'dart:math';

import 'package:flutter/material.dart';

import 'api.dart';
import 'aviso_status.dart';

const _ink = Color(0xff102d26);
const _muted = Color(0xff52655e);
const _border = Color(0xffe1e8df);

class DetalheOferta extends StatelessWidget {
  const DetalheOferta({
    super.key,
    required this.oferta,
    required this.api,
    required this.municipioInicial,
  });

  final Map<String, dynamic> oferta;
  final Api api;
  final String municipioInicial;

  Future<void> _abrirCotacao(BuildContext context) async {
    final sessaoExpirada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _PaginaCotacao(
          oferta: oferta,
          api: api,
          municipioInicial: municipioInicial,
        ),
      ),
    );
    if (context.mounted && sessaoExpirada == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final nome = oferta['produto'] as String;
    final demo = nome.startsWith('[DEMO] ');
    final quantidade = '${oferta['quantidade']}'
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    final km = oferta['distanciaKm'] as num?;
    final entrega = oferta['permiteEntrega'] == true;
    final retirada = oferta['permiteRetirada'] == true;
    final unidade = oferta['unidade'];
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes da oferta')),
      bottomNavigationBar: entrega || retirada
          ? SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton.icon(
                      onPressed: () => _abrirCotacao(context),
                      icon: const Icon(Icons.calculate_outlined),
                      label: const Text('Cotar entrega ou retirada'),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: _ConteudoOferta(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_ink, Color(0xff19483b)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xff29554a),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.eco_outlined,
                    color: Color(0xffc6ebd4),
                    size: 26,
                  ),
                ),
                if (demo)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      'Oferta demonstrativa',
                      style: theme.labelLarge?.copyWith(
                        color: const Color(0xfff6d794),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  demo ? nome.substring('[DEMO] '.length) : nome,
                  style: theme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${oferta['organizacao']}',
                  style: theme.bodyLarge?.copyWith(
                    color: const Color(0xffd0e9de),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      reais(oferta['precoCentavos'] as int),
                      style: theme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'por $unidade',
                      style: theme.bodyMedium?.copyWith(
                        color: const Color(0xffd0e9de),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _PainelOferta(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined),
                title: Text('${oferta['municipio']}'),
                subtitle: km == null
                    ? null
                    : Text(
                        '${km.toStringAsFixed(1).replaceAll('.', ',')} km da origem',
                      ),
              ),
              const Divider(height: 12, color: _border),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text('$quantidade $unidade'),
                subtitle: const Text('Quantidade disponível'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Como receber',
            style: theme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _PainelOferta(
            children: [
              if (entrega)
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.local_shipping_outlined),
                  title: Text('Entrega'),
                  subtitle: Text(
                    'Consulte o frete e a cobertura da sua cidade.',
                  ),
                ),
              if (entrega && retirada)
                const Divider(height: 12, color: _border),
              if (retirada)
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.storefront_outlined),
                  title: Text('Retirada'),
                  subtitle: Text('Retire o produto no município da oferta.'),
                ),
              if (!entrega && !retirada)
                const Text('Nenhuma modalidade disponível para esta oferta.'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaginaCotacao extends StatefulWidget {
  const _PaginaCotacao({
    required this.oferta,
    required this.api,
    required this.municipioInicial,
  });

  final Map<String, dynamic> oferta;
  final Api api;
  final String municipioInicial;

  @override
  State<_PaginaCotacao> createState() => _PaginaCotacaoState();
}

class _PaginaCotacaoState extends State<_PaginaCotacao> {
  static final _municipioUf = RegExp(
    r'^[^/]+/\s*(AC|AL|AP|AM|BA|CE|DF|ES|GO|MA|MT|MS|MG|PA|PB|PR|PE|PI|RJ|RN|RS|RO|RR|SC|SP|SE|TO)$',
    caseSensitive: false,
  );

  late final _destino = TextEditingController(text: widget.municipioInicial);
  final _quantidade = TextEditingController(text: '1');
  final _focoDestino = FocusNode();
  final _focoQuantidade = FocusNode();
  final _secaoResultado = GlobalKey();

  late bool _entrega = widget.oferta['permiteEntrega'] == true;
  bool _calculando = false;
  String? _erroDestino, _erroQuantidade, _erroGeral;
  Map<String, dynamic>? _resultado;
  Map<String, dynamic>? _pedido;
  bool _solicitando = false;
  bool _enviado = false;
  String? _erroPedido;

  @override
  void dispose() {
    _destino.dispose();
    _quantidade.dispose();
    _focoDestino.dispose();
    _focoQuantidade.dispose();
    super.dispose();
  }

  void _limparRetorno() {
    _erroGeral = null;
    _erroDestino = null;
    _erroQuantidade = null;
    _resultado = null;
    _pedido = null;
    _enviado = false;
    _erroPedido = null;
  }

  void _selecionarModalidade(bool entrega) => setState(() {
    _entrega = entrega;
    _limparRetorno();
  });

  void _alterarCampo(String _) => setState(_limparRetorno);

  void _revelarRetorno() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final secao = _secaoResultado.currentContext;
      if (!mounted || secao == null) return;
      Scrollable.ensureVisible(
        secao,
        alignment: .25,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
      );
    });
  }

  Future<void> _calcular() async {
    if (_calculando || _solicitando) return;
    final destino = _destino.text.trim();
    final quantidade = numero(_quantidade.text, 3);
    setState(_limparRetorno);
    if (quantidade == null || quantidade > 1000000) {
      setState(() => _erroQuantidade = 'Informe uma quantidade válida.');
      _focoQuantidade.requestFocus();
      return;
    }
    if (_entrega && (destino.length > 120 || !_municipioUf.hasMatch(destino))) {
      setState(() => _erroDestino = 'Informe o município de entrega e a UF.');
      _focoDestino.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _calculando = true);
    final caminho = Uri(
      path: '/api/v1/ofertas/${widget.oferta['id']}/cotacao',
      queryParameters: {
        'quantidade': quantidade.toString(),
        'modalidade': _entrega ? 'entrega' : 'retirada',
        if (_entrega) 'municipio': destino,
      },
    ).toString();

    FocusNode? corrigir;
    try {
      final dados = await widget.api.call('GET', caminho);
      if (!mounted) return;
      _resultado = Map<String, dynamic>.from(dados as Map);
      final cotacao = _resultado!;
      if (cotacao['disponivel'] == true) {
        _pedido = {
          'id': _novoId(),
          'ofertaId': widget.oferta['id'],
          'quantidade': quantidade,
          'modalidade': _entrega ? 'entrega' : 'retirada',
          if (_entrega) 'municipio': destino,
          'mercadoriaCentavos': cotacao['mercadoriaCentavos'],
          'freteCentavos': cotacao['freteCentavos'],
        };
      }
    } on ApiError catch (e) {
      if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
      if (e.status == 401 && widget.api.token != null) {
        Navigator.of(context).pop(true);
        return;
      }
      if (e.status == 409) {
        _erroQuantidade = e.message;
        corrigir = _focoQuantidade;
      } else {
        _erroGeral = e.status == 404
            ? 'Cotação indisponível. A oferta pode ter sido encerrada.'
            : e.message;
      }
    } catch (_) {
      if (!mounted) return;
      _erroGeral = 'Não foi possível obter a cotação. Tente novamente.';
    } finally {
      if (mounted) setState(() => _calculando = false);
    }
    if (corrigir != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) corrigir?.requestFocus();
      });
    } else {
      _revelarRetorno();
    }
  }

  @override
  Widget build(BuildContext context) {
    final oferta = widget.oferta;
    final nome = (oferta['produto'] as String).replaceFirst('[DEMO] ', '');
    final unidade = oferta['unidade'];
    final theme = Theme.of(context).textTheme;
    final resultado = _resultado;
    final erroGeral = _erroGeral;

    return Scaffold(
      appBar: AppBar(title: const Text('Cotação')),
      body: _ConteudoOferta(
        children: [
          _PainelOferta(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.eco_outlined)),
                title: Text(
                  nome,
                  style: theme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${reais(oferta['precoCentavos'] as int)} por $unidade',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _PainelOferta(
            children: [
              Text(
                'Como quer receber?',
                style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  if (oferta['permiteEntrega'] == true)
                    ChoiceChip(
                      label: const Text('Entrega'),
                      avatar: const Icon(
                        Icons.local_shipping_outlined,
                        size: 18,
                      ),
                      selected: _entrega,
                      onSelected: _calculando || _solicitando
                          ? null
                          : (_) => _selecionarModalidade(true),
                    ),
                  if (oferta['permiteRetirada'] == true)
                    ChoiceChip(
                      label: const Text('Retirada'),
                      avatar: const Icon(Icons.storefront_outlined, size: 18),
                      selected: !_entrega,
                      onSelected: _calculando || _solicitando
                          ? null
                          : (_) => _selecionarModalidade(false),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (_entrega) ...[
                TextField(
                  controller: _destino,
                  focusNode: _focoDestino,
                  enabled: !_calculando && !_solicitando,
                  onChanged: _alterarCampo,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _focoQuantidade.requestFocus(),
                  decoration: InputDecoration(
                    labelText: 'Município de entrega / UF',
                    hintText: 'Ex.: Amargosa/BA',
                    errorText: _erroDestino,
                    errorMaxLines: 2,
                    prefixIcon: const Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _quantidade,
                focusNode: _focoQuantidade,
                enabled: !_calculando && !_solicitando,
                onChanged: _alterarCampo,
                onSubmitted: (_) => _calcular(),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Quantidade ($unidade)',
                  errorText: _erroQuantidade,
                  errorMaxLines: 3,
                  prefixIcon: const Icon(Icons.scale_outlined),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _calculando || _solicitando ? null : _calcular,
                icon: _calculando
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.calculate_outlined),
                label: Text(_calculando ? 'Calculando…' : 'Calcular cotação'),
              ),
            ],
          ),
          if (erroGeral != null || resultado != null) ...[
            const SizedBox(height: 16),
            Semantics(
              key: _secaoResultado,
              container: true,
              liveRegion: true,
              child: erroGeral != null
                  ? _AvisoCotacao(texto: erroGeral, erro: true)
                  : _mostrarResultado(resultado!),
            ),
          ],
        ],
      ),
    );
  }

  String _novoId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _solicitarPedido() async {
    if (_solicitando || _enviado || _pedido == null) return;
    setState(() {
      _solicitando = true;
      _erroPedido = null;
    });
    try {
      await widget.api.call('POST', '/api/v1/pedidos', _pedido);
      if (mounted) _enviado = true;
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.status == 401 && widget.api.token != null) {
        Navigator.pop(context, true);
        return;
      }
      _erroPedido = e.status == 404
          ? 'Pedidos indisponíveis neste servidor.'
          : e.message;
    } catch (_) {
      if (mounted) _erroPedido = 'Não foi possível enviar. Tente novamente.';
    } finally {
      if (mounted) setState(() => _solicitando = false);
    }
  }

  Widget _mostrarResultado(Map<String, dynamic> resultado) {
    if (resultado['disponivel'] == true) {
      final theme = Theme.of(context).textTheme;
      return _PainelOferta(
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Color(0xff16624a)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cotação disponível',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xff16624a),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LinhaCotacao('Mercadoria', resultado['mercadoriaCentavos'] as int),
          _LinhaCotacao('Frete', resultado['freteCentavos'] as int),
          const Divider(height: 22, color: _border),
          _LinhaCotacao(
            'Total',
            resultado['totalCentavos'] as int,
            estilo: theme.titleLarge?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          if (_enviado)
            const AvisoStatus(
              texto:
                  'Pedido enviado. Acompanhe o aceite em Pedidos → Meus pedidos.',
              status: StatusAviso.sucesso,
            )
          else ...[
            if (_erroPedido case final erro?)
              AvisoStatus(texto: erro, status: StatusAviso.erro),
            FilledButton(
              onPressed: _solicitando || _calculando ? null : _solicitarPedido,
              child: Text(_solicitando ? 'Enviando…' : 'Solicitar pedido'),
            ),
            const Text('O estoque será reservado quando o produtor aceitar.'),
          ],
        ],
      );
    }
    return _AvisoCotacao(
      texto: switch (resultado['motivo']) {
        'pedido_minimo' =>
          'A entrega exige mercadoria no valor mínimo de ${reais(resultado['pedidoMinimoCentavos'] as int)}.',
        'sem_retirada' => 'Esta oferta não permite retirada.',
        _ =>
          resultado['permiteRetirada'] == true
              ? 'Sem entrega para esse município. Você pode cotar a retirada.'
              : 'Sem entrega para esse município.',
      },
    );
  }
}

class _ConteudoOferta extends StatelessWidget {
  const _ConteudoOferta({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ],
  );
}

class _PainelOferta extends StatelessWidget {
  const _PainelOferta({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _LinhaCotacao extends StatelessWidget {
  const _LinhaCotacao(this.rotulo, this.centavos, {this.estilo});

  final String rotulo;
  final int centavos;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(rotulo, style: estilo ?? const TextStyle(color: _muted)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            reais(centavos),
            textAlign: TextAlign.end,
            style: estilo ?? const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _AvisoCotacao extends StatelessWidget {
  const _AvisoCotacao({required this.texto, this.erro = false});

  final String texto;
  final bool erro;

  @override
  Widget build(BuildContext context) => AvisoStatus(
    texto: texto,
    status: erro ? StatusAviso.erro : StatusAviso.atencao,
  );
}
