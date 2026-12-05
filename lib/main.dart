import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'agro_theme.dart';
import 'api.dart';
import 'aviso_status.dart';
import 'explorar.dart';
import 'municipios.dart';
import 'pedidos.dart';
import 'detalhe_oferta.dart';

void main() => runApp(const AgroSonarApp());

class AgroSonarApp extends StatelessWidget {
  const AgroSonarApp({super.key, this.api});

  final Api? api;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AgroSonar',
    debugShowCheckedModeBanner: false,
    theme: agroTheme(),
    home: Inicio(api: api),
  );
}

class Inicio extends StatefulWidget {
  const Inicio({super.key, this.api});

  final Api? api;
  @override
  State<Inicio> createState() => _InicioState();
}

enum _Aba { explorar, pedidos, vender, conta, organizacoes }

class _InicioState extends State<Inicio> {
  static const _chaveTokenSessao = 'agrosonar.access_token';
  late final Api api = widget.api ?? Api();
  final nome = TextEditingController();
  final email = TextEditingController();
  final senha = TextEditingController();
  final orgNome = TextEditingController();
  final peso = TextEditingController(text: '5000');
  final preco = TextEditingController(text: '1,90');
  final produtoOferta = TextEditingController();
  final quantidadeOferta = TextEditingController(text: '100');
  final precoOferta = TextEditingController(text: '1,00');
  final pesoOferta = TextEditingController();
  final municipioOferta = TextEditingController(text: 'Bom Jesus da Lapa/BA');
  final filtroProduto = TextEditingController();
  final filtroMunicipio = TextEditingController();
  final emailRecuperacao = TextEditingController();
  final tokenRecuperacao = TextEditingController();
  final novaSenhaRecuperacao = TextEditingController();
  final cidadeFrete = TextEditingController();
  final valorFrete = TextEditingController();
  final minimoFrete = TextEditingController();
  String? organizacaoComCoberturaAberta;
  List<Map<String, dynamic>> tarifasEntrega = [];
  bool cadastro = false, busy = false, ocultar = true;
  bool restaurandoSessao = true;
  bool permiteRetirada = true, permiteEntrega = false;
  String? mensagem;
  bool mensagemErro = false;
  bool mensagemGuia = false;
  bool mensagemAtencao = false;
  TextEditingController? campoPendente;
  final focos = <TextEditingController, FocusNode>{};
  Municipio? origemGps;
  Municipio? referenciaRegional;
  List<({String nome, Municipio ponto, double? km})> cidadesNoRadar = [];
  Map<String, dynamic>? perfil, selecionada, simulacao;
  List<Map<String, dynamic>> organizacoes = [];
  List<Map<String, dynamic>> minhasOfertas = [];
  List<Map<String, dynamic>> ofertasRadar = [];
  String? ofertaEmEdicaoId;
  final resultadosSonar = GlobalKey();
  bool radarConsultado = false;
  bool mostrarRadar = true;
  bool recuperarSenha = false;
  bool inserirCodigoRecuperacao = false;
  int raioSonarKm = 20;
  Municipios? municipiosSonar;
  String tipo = 'produtor';
  String unidadeOferta = 'kg';
  _Aba aba = _Aba.explorar;
  bool simuladorAberto = false;
  static const tipos = {
    'produtor': 'Produtor',
    'comprador': 'Comprador',
    'cooperativa': 'Cooperativa',
    'associacao': 'Associação',
  };

  @override
  void initState() {
    super.initState();
    restaurarSessao();
  }

  Future<void> restaurarSessao() async {
    try {
      final preferencias = await SharedPreferences.getInstance();
      final token = preferencias.getString(_chaveTokenSessao);
      if (token != null && token.isNotEmpty) {
        api.token = token;
        perfil = Map<String, dynamic>.from(
          await api.call('GET', '/api/v1/auth/me') as Map,
        );
        await carregarOrganizacoes();
      }
    } on ApiError catch (e) {
      if (e.status == 401) {
        await limparSessao();
      } else {
        mensagem = 'Não foi possível restaurar sua sessão. Verifique a conexão.';
        mensagemErro = true;
      }
    } catch (_) {
      mensagem = 'Não foi possível restaurar sua sessão. Verifique a conexão.';
      mensagemErro = true;
    } finally {
      if (mounted) setState(() => restaurandoSessao = false);
    }
  }

  @override
  void dispose() {
    for (final c in [
      nome,
      email,
      senha,
      orgNome,
      peso,
      preco,
      produtoOferta,
      quantidadeOferta,
      precoOferta,
      pesoOferta,
      municipioOferta,
      filtroProduto,
      filtroMunicipio,
      emailRecuperacao,
      tokenRecuperacao,
      novaSenhaRecuperacao,
      cidadeFrete,
      valorFrete,
      minimoFrete,
    ]) {
      c.dispose();
    }
    for (final foco in focos.values) {
      foco.dispose();
    }
    super.dispose();
  }

  Never preencher(TextEditingController campo, String aviso) {
    campoPendente = campo;
    throw ApiError(aviso);
  }

  Future<void> executar(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      mensagem = null;
      mensagemErro = false;
      mensagemGuia = false;
      mensagemAtencao = false;
      campoPendente = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.status == 401 && api.token != null) await limparSessao();
      setState(() {
        mensagem = e.message;
        mensagemErro = campoPendente == null;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          mensagemErro = true;
          mensagem = 'Não foi possível concluir a operação. Tente novamente.';
        });
    } finally {
      if (mounted) {
        setState(() => busy = false);
        final foco = focos[campoPendente];
        if (foco != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && foco.context != null) foco.requestFocus();
          });
        }
      }
    }
  }

  Future<void> limparSessao() async {
    api.token = null;
    perfil = null;
    selecionada = null;
    simulacao = null;
    organizacoes = [];
    minhasOfertas = [];
    organizacaoComCoberturaAberta = null;
    tarifasEntrega = [];
    cidadeFrete.clear();
    valorFrete.clear();
    minimoFrete.clear();
    limparRadar();
    aba = _Aba.explorar;
    simuladorAberto = false;
    filtroProduto.clear();
    filtroMunicipio.clear();
    origemGps = null;
    referenciaRegional = null;
    senha.clear();
    orgNome.clear();
    produtoOferta.clear();
    quantidadeOferta.text = '100';
    precoOferta.text = '1,00';
    pesoOferta.clear();
    unidadeOferta = 'kg';
    permiteRetirada = true;
    permiteEntrega = false;
    try {
      final preferencias = await SharedPreferences.getInstance();
      await preferencias.remove(_chaveTokenSessao);
    } catch (_) {
      // A sessão em memória já foi encerrada; falha de armazenamento não deve
      // impedir o usuário de sair da conta.
    }
  }

  Future<void> autenticar() => executar(() async {
    if (email.text.trim().isEmpty || !email.text.contains('@')) {
      preencher(email, 'Informe seu e-mail e sua senha.');
    }
    if (senha.text.isEmpty) preencher(senha, 'Informe seu e-mail e sua senha.');
    if (cadastro) {
      if (nome.text.trim().isEmpty) preencher(nome, 'Informe seu nome.');
      if (senha.text.length < 12 || senha.text.length > 128) {
        preencher(senha, 'A senha deve ter de 12 a 128 caracteres.');
      }
      await api.call('POST', '/api/v1/auth/cadastro', {
        'nome': nome.text.trim(),
        'email': email.text.trim(),
        'senha': senha.text,
      });
      if (!mounted) return;
      cadastro = false;
      senha.clear();
      mensagem = 'Conta criada. Digite sua senha para entrar.';
      return;
    }
    final result = await api.call('POST', '/api/v1/auth/login', {
      'email': email.text.trim(),
      'senha': senha.text,
    });
    api.token = result['accessToken'] as String;
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setString(_chaveTokenSessao, api.token!);
    senha.clear();
    perfil = Map<String, dynamic>.from(
      await api.call('GET', '/api/v1/auth/me') as Map,
    );
    await carregarOrganizacoes();
    aba = _Aba.explorar;
  });

  Future<void> solicitarRecuperacao() => executar(() async {
    final endereco = emailRecuperacao.text.trim();
    if (endereco.isEmpty || !endereco.contains('@')) {
      preencher(emailRecuperacao, 'Informe o e-mail usado na conta.');
    }
    await api.call('POST', '/api/v1/auth/recuperar-senha', {'email': endereco});
    inserirCodigoRecuperacao = true;
    mensagem =
        'Se o e-mail estiver cadastrado, enviaremos um código de recuperação.';
  });

  Future<void> confirmarRecuperacao() => executar(() async {
    if (tokenRecuperacao.text.trim().length != 64) {
      preencher(
        tokenRecuperacao,
        'Cole o código completo recebido por e-mail.',
      );
    }
    if (novaSenhaRecuperacao.text.length < 12 ||
        novaSenhaRecuperacao.text.length > 128) {
      preencher(
        novaSenhaRecuperacao,
        'A nova senha deve ter entre 12 e 128 caracteres.',
      );
    }
    await api.call('POST', '/api/v1/auth/confirmar-recuperacao', {
      'email': emailRecuperacao.text.trim(),
      'token': tokenRecuperacao.text.trim(),
      'novaSenha': novaSenhaRecuperacao.text,
    });
    recuperarSenha = false;
    inserirCodigoRecuperacao = false;
    email.text = emailRecuperacao.text.trim();
    senha.clear();
    tokenRecuperacao.clear();
    novaSenhaRecuperacao.clear();
    mensagem = 'Senha redefinida. Entre com sua nova senha.';
  });

  Future<void> carregarOrganizacoes() async {
    final result = await api.call('GET', '/api/v1/organizacoes') as List;
    organizacoes = result
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (selecionada != null &&
        !organizacoes.any((o) => o['id'] == selecionada!['id']))
      selecionada = null;
  }

  Future<void> consultarMinhasOfertas() async {
    if (selecionada == null) {
      throw ApiError('Selecione uma organização antes de consultar ofertas.');
    }
    final result =
        await api.call(
              'GET',
              '/api/v1/organizacoes/${selecionada!['id']}/ofertas',
            )
            as List;
    minhasOfertas = result
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> carregarMinhasOfertas() => executar(() async {
    await consultarMinhasOfertas();
    mensagem = 'Ofertas atualizadas.';
  });

  Future<void> buscarRadar() async {
    var concluida = false;
    await executar(() async {
      final origemDigitada = filtroMunicipio.text.trim();
      final produto = filtroProduto.text.trim();
      final municipios = municipiosSonar ??= await Municipios.carregar();
      final origem = origemGps ?? municipios.buscar(origemDigitada);
      if (origem == null) {
        preencher(
          filtroMunicipio,
          'Escolha uma cidade, informe município/UF ou use o GPS.',
        );
      }

      FocusScope.of(context).unfocus();
      const limite = 100;
      final encontradas = <Map<String, dynamic>>[];
      for (var pagina = 1; pagina <= 10000; pagina++) {
        final path = Uri(
          path: '/api/v1/ofertas',
          queryParameters: {
            'limite': '$limite',
            'pagina': '$pagina',
            if (produto.isNotEmpty) 'produto': produto,
          },
        ).toString();
        final ofertas = await api.call('GET', path) as List;
        if (!mounted) return;
        for (final item in ofertas) {
          final oferta = Map<String, dynamic>.from(item as Map);
          final destino = municipios.buscar(oferta['municipio'] as String);
          if (destino == null) continue;
          final distancia = origem.distanciaKm(destino);
          oferta['distanciaKm'] = distancia;
          oferta['rumo'] = origem.rumoPara(destino);
          encontradas.add(oferta);
        }
        if (ofertas.length < limite) break;
      }
      encontradas.sort(
        (a, b) =>
            (a['distanciaKm'] as double).compareTo(b['distanciaKm'] as double),
      );
      referenciaRegional = origem;
      cidadesNoRadar = municipios.listar(
        '',
        origem: origem,
        limiteKm: 50,
        limite: 80,
      );
      ofertasRadar = encontradas;
      radarConsultado = true;
      concluida = true;
    });
    if (!mounted || !concluida) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = resultadosSonar.currentContext;
      if (!mounted || alvo == null) return;
      Scrollable.ensureVisible(
        alvo,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
      );
    });
  }

  void limparRadar() {
    radarConsultado = false;
    ofertasRadar = [];
    cidadesNoRadar = [];
  }

  Future<void> usarGps() async {
    var localizado = false;
    await executar(() async {
      if (!await Geolocator.isLocationServiceEnabled()) {
        mensagemAtencao = true;
        mensagem = 'Ative a localização do celular ou escolha uma cidade.';
        return;
      }
      var permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao != LocationPermission.whileInUse &&
          permissao != LocationPermission.always) {
        mensagemAtencao = true;
        mensagem =
            'Permita a localização nas configurações do Android ou escolha uma cidade.';
        return;
      }
      final posicao = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      origemGps = Municipio(posicao.latitude, posicao.longitude);
      referenciaRegional = origemGps;
      filtroMunicipio.clear();
      limparRadar();
      localizado = true;
    });
    if (mounted && localizado) await buscarRadar();
  }

  Future<void> escolherCidade() async {
    Municipios municipios;
    try {
      municipios = municipiosSonar ??= await Municipios.carregar();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        mensagem = 'Não foi possível abrir a lista de cidades.';
        mensagemErro = true;
      });
      return;
    }
    if (!mounted) return;
    final referencia =
        origemGps ??
        municipios.buscar(filtroMunicipio.text) ??
        referenciaRegional;
    var filtro = '';
    final cidade = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizar) {
          final sugestoes = municipios.listar(
            filtro,
            origem: referencia,
            limiteKm: filtro.isEmpty && referencia != null ? 50 : null,
          );
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: FractionallySizedBox(
                heightFactor: .72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      referencia == null
                          ? 'Escolher cidade'
                          : 'Cidades da região',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (valor) =>
                          atualizar(() => filtro = valor.trim()),
                      decoration: const InputDecoration(
                        labelText: 'Buscar município ou município/UF',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (referencia != null && filtro.isEmpty)
                      const Text('Sedes municipais em até 50 km da origem.'),
                    Expanded(
                      child: sugestoes.isEmpty
                          ? const Center(
                              child: Text(
                                'Nenhuma cidade encontrada. Digite outro nome.',
                              ),
                            )
                          : ListView.builder(
                              itemCount: sugestoes.length,
                              itemBuilder: (context, index) {
                                final item = sugestoes[index];
                                return ListTile(
                                  leading: const Icon(Icons.place_outlined),
                                  title: Text(item.nome),
                                  subtitle: item.km == null
                                      ? null
                                      : Text(
                                          '${item.km!.toStringAsFixed(1)} km da origem',
                                        ),
                                  onTap: () =>
                                      Navigator.pop(context, item.nome),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || cidade == null) return;
    setState(() {
      origemGps = null;
      filtroMunicipio.text = cidade;
      limparRadar();
    });
    await buscarRadar();
  }

  void prepararEdicao(Map<String, dynamic> oferta) {
    setState(() {
      ofertaEmEdicaoId = oferta['id'] as String;
      produtoOferta.text = oferta['produto'] as String;
      quantidadeOferta.text = '${oferta['quantidade']}';
      unidadeOferta = oferta['unidade'] as String;
      precoOferta.text = ((oferta['precoCentavos'] as int) / 100)
          .toStringAsFixed(2)
          .replaceAll('.', ',');
      pesoOferta.text = oferta['pesoPorEmbalagemGramas']?.toString() ?? '';
      municipioOferta.text = oferta['municipio'] as String;
      permiteRetirada = oferta['permiteRetirada'] as bool;
      permiteEntrega = oferta['permiteEntrega'] as bool;
      mensagemGuia = true;
      mensagemErro = false;
      campoPendente = null;
      mensagem = 'Editando oferta. Altere os campos e salve.';
    });
  }

  void cancelarEdicao() => setState(() {
    ofertaEmEdicaoId = null;
    produtoOferta.clear();
    quantidadeOferta.text = '100';
    precoOferta.text = '1,00';
    pesoOferta.clear();
    unidadeOferta = 'kg';
    permiteRetirada = true;
    permiteEntrega = false;
  });

  Future<void> publicarOferta() => executar(() async {
    if (selecionada == null) {
      throw ApiError('Selecione uma organização antes de publicar.');
    }
    final produto = produtoOferta.text.trim();
    final quantidade = numero(quantidadeOferta.text, 3);
    final preco = numero(precoOferta.text, 2);
    final municipio = municipioOferta.text.trim();
    final pesoTexto = pesoOferta.text.trim();
    final pesoGramas = pesoTexto.isEmpty ? null : int.tryParse(pesoTexto);

    if (produto.isEmpty) preencher(produtoOferta, 'Informe o produto.');
    if (quantidade == null)
      preencher(quantidadeOferta, 'Informe uma quantidade válida.');
    if (preco == null) preencher(precoOferta, 'Informe um preço válido.');
    if (municipio.isEmpty) preencher(municipioOferta, 'Informe o município.');
    if (pesoTexto.isNotEmpty && (pesoGramas == null || pesoGramas <= 0)) {
      preencher(pesoOferta, 'Informe o peso da embalagem em gramas.');
    }
    if ((unidadeOferta == 'caixa' || unidadeOferta == 'saco') &&
        pesoGramas == null) {
      preencher(pesoOferta, 'Informe o peso da caixa ou do saco em gramas.');
    }
    if (!permiteRetirada && !permiteEntrega) {
      throw ApiError('Marque retirada, entrega ou ambas.');
    }

    final payload = {
      'produto': produto,
      'quantidade': quantidade,
      'unidade': unidadeOferta,
      'precoPorUnidade': preco,
      'pesoPorEmbalagemGramas': pesoGramas,
      'municipio': municipio,
      'permiteRetirada': permiteRetirada,
      'permiteEntrega': permiteEntrega,
    };
    if (ofertaEmEdicaoId == null) {
      await api.call(
        'POST',
        '/api/v1/organizacoes/${selecionada!['id']}/ofertas',
        payload,
      );
    } else {
      await api.call('PUT', '/api/v1/ofertas/$ofertaEmEdicaoId', payload);
    }
    ofertaEmEdicaoId = null;
    produtoOferta.clear();
    await consultarMinhasOfertas();
    mensagem = 'Oferta salva.';
  });

  Future<void> encerrarOferta(String id) => executar(() async {
    await api.call('POST', '/api/v1/ofertas/$id/encerrar');
    await consultarMinhasOfertas();
    mensagem = 'Oferta encerrada.';
  });

  Future<void> sair() => executar(() async {
    try {
      await api.call('POST', '/api/v1/auth/logout');
    } on ApiError catch (e) {
      if (e.status != 401) rethrow;
    }
    await limparSessao();
  });

  Widget campo(
    TextEditingController c,
    String label, {
    bool secret = false,
    TextInputType? keyboard,
    String? help,
    IconData? icone,
    Widget? acao,
    bool ocultarContador = false,
    double espacoInferior = 16,
    int? max,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    TextInputAction? acaoTeclado,
  }) => Padding(
    padding: EdgeInsets.only(bottom: espacoInferior),
    child: TextField(
      controller: c,
      focusNode: focos.putIfAbsent(c, FocusNode.new),
      onChanged: (valor) {
        if (campoPendente == c) {
          setState(() {
            campoPendente = null;
            mensagem = null;
          });
        }
        onChanged?.call(valor);
      },
      enabled: !busy,
      obscureText: secret && ocultar,
      autocorrect: !secret,
      enableSuggestions: !secret,
      maxLength: max,
      keyboardType: keyboard,
      textInputAction: onSubmitted == null
          ? null
          : (acaoTeclado ?? TextInputAction.done),
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icone == null ? null : Icon(icone),
        counterText: ocultarContador ? '' : null,
        helperText: help,
        errorText: campoPendente == c ? mensagem : null,
        suffixIcon: secret
            ? IconButton(
                onPressed: () => setState(() => ocultar = !ocultar),
                tooltip: ocultar ? 'Mostrar senha' : 'Ocultar senha',
                icon: Icon(
                  ocultar
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : acao,
      ),
    ),
  );

  Widget titulo(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w800,
            color: Color(0xff163e2e),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 16, color: Color(0xff52675c)),
        ),
      ],
    ),
  );

  Widget cartao(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    margin: const EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xffdde5d9)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget login() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      titulo(
        recuperarSenha
            ? 'Recuperar acesso'
            : cadastro
            ? 'Faça parte do AgroSonar'
            : 'Do campo, mais perto.',
        recuperarSenha
            ? 'Informe o e-mail da conta para receber as instruções.'
            : 'Conectando quem produz a quem compra.',
      ),
      cartao([
        Text(
          recuperarSenha
              ? 'Esqueceu sua senha?'
              : cadastro
              ? 'Criar minha conta'
              : 'Acesse sua conta',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        if (cadastro && !recuperarSenha) campo(nome, 'Seu nome', max: 120),
        if (recuperarSenha && !inserirCodigoRecuperacao)
          campo(
            emailRecuperacao,
            'E-mail da conta',
            keyboard: TextInputType.emailAddress,
          )
        else if (recuperarSenha) ...[
          campo(tokenRecuperacao, 'Código recebido por e-mail', max: 64),
          campo(
            novaSenhaRecuperacao,
            'Nova senha',
            secret: true,
            help: 'Use entre 12 e 128 caracteres.',
            onSubmitted: (_) => confirmarRecuperacao(),
          ),
        ] else ...[
          campo(
            email,
            'E-mail',
            keyboard: TextInputType.emailAddress,
            acaoTeclado: TextInputAction.next,
            onSubmitted: (_) => focos[senha]?.requestFocus(),
          ),
          campo(
            senha,
            'Senha',
            secret: true,
            help: cadastro ? 'Use entre 12 e 128 caracteres.' : null,
            onSubmitted: (_) => autenticar(),
          ),
        ],
        FilledButton(
          onPressed: busy
              ? null
              : recuperarSenha
              ? inserirCodigoRecuperacao
                    ? confirmarRecuperacao
                    : solicitarRecuperacao
              : autenticar,
          child: Text(
            recuperarSenha
                ? inserirCodigoRecuperacao
                      ? 'Redefinir senha'
                      : 'Enviar código'
                : cadastro
                ? 'Criar conta'
                : 'Entrar',
          ),
        ),
        if (!cadastro && !recuperarSenha)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      recuperarSenha = true;
                      emailRecuperacao.text = email.text.trim();
                      mensagem = null;
                    }),
              child: const Text('Esqueci minha senha'),
            ),
          ),
        Center(
          child: TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    if (recuperarSenha) {
                      recuperarSenha = false;
                      inserirCodigoRecuperacao = false;
                      tokenRecuperacao.clear();
                      novaSenhaRecuperacao.clear();
                    } else {
                      cadastro = !cadastro;
                    }
                    mensagem = null;
                    senha.clear();
                  }),
            child: Text(
              recuperarSenha
                  ? 'Voltar para entrar'
                  : cadastro
                  ? 'Já tenho uma conta'
                  : 'Quero me cadastrar',
            ),
          ),
        ),
      ]),
      OutlinedButton.icon(
        onPressed: busy
            ? null
            : () => executar(() async {
                await api.call('GET', '/health/ready');
                mensagem = 'Conexão com o servidor confirmada.';
              }),
        icon: const Icon(Icons.wifi),
        label: const Text('Verificar conexão'),
      ),
      const SizedBox(height: 16),
      const Text(
        'Versão de testes • Piloto em Bom Jesus da Lapa/BA',
        textAlign: TextAlign.center,
      ),
    ],
  );

  Widget orgs() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      titulo(
        'Seu espaço no campo',
        'Olá, ${perfil?['nome'] ?? ''}. Selecione a organização com que deseja trabalhar.',
      ),
      if (organizacoes.isEmpty)
        cartao([
          const Icon(Icons.agriculture_outlined, size: 38),
          const SizedBox(height: 12),
          const Text(
            'Você ainda não tem uma organização.',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Cadastre seu espaço como produtor, comprador, cooperativa ou associação.',
          ),
        ]),
      for (final o in organizacoes)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: Icon(
                selecionada?['id'] == o['id']
                    ? Icons.check_circle
                    : Icons.business_outlined,
              ),
              title: Text(o['nome'] as String),
              subtitle: Text(tipos[o['tipo']] ?? o['tipo'] as String),
              onTap: busy
                  ? null
                  : () => executar(() async {
                      selecionada = Map<String, dynamic>.from(
                        await api.call('GET', '/api/v1/organizacoes/${o['id']}')
                            as Map,
                      );
                      mensagem =
                          'Organização selecionada: ${selecionada!['nome']}';
                    }),
            ),
          ),
        ),
      TextButton.icon(
        onPressed: busy ? null : () => executar(carregarOrganizacoes),
        icon: const Icon(Icons.refresh),
        label: const Text('Atualizar lista'),
      ),
      const SizedBox(height: 12),
      cartao([
        const Text(
          'Nova organização',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        campo(orgNome, 'Nome da organização', max: 120),
        DropdownButtonFormField<String>(
          initialValue: tipo,
          decoration: const InputDecoration(labelText: 'Como você participa?'),
          items: tipos.entries
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: busy ? null : (value) => setState(() => tipo = value!),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy
              ? null
              : () => executar(() async {
                  if (orgNome.text.trim().isEmpty)
                    preencher(orgNome, 'Informe o nome da organização.');
                  final nova = await api.call('POST', '/api/v1/organizacoes', {
                    'nome': orgNome.text.trim(),
                    'tipo': tipo,
                  });
                  orgNome.clear();
                  selecionada = Map<String, dynamic>.from(nova as Map);
                  await carregarOrganizacoes();
                  mensagem = 'Organização criada.';
                }),
          child: const Text('Criar organização'),
        ),
      ]),
    ],
  );

  Widget simular() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      titulo(
        'Antes de negociar',
        'Confira o valor da mercadoria e a taxa acrescentada ao comprador.',
      ),
      cartao([
        campo(
          peso,
          'Quantidade (kg)',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          help: 'Ex.: 5000 ou 125,500. Sem separador de milhar.',
        ),
        campo(
          preco,
          'Preço por kg (R\$)',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          help: 'Ex.: 1,90. Valor informado por você.',
        ),
        FilledButton(
          onPressed: busy
              ? null
              : () => executar(() async {
                  simulacao = null;
                  final kg = numero(peso.text, 3),
                      valor = numero(preco.text, 2);
                  if (kg == null || valor == null)
                    throw ApiError(
                      'Informe peso e preço positivos, sem separadores de milhar.',
                    );
                  simulacao = Map<String, dynamic>.from(
                    await api.call('POST', '/api/v1/simulacoes/venda', {
                          'quantidadeKg': kg,
                          'precoPorKg': valor,
                        })
                        as Map,
                  );
                }),
          child: const Text('Calcular no servidor'),
        ),
      ]),
      if (simulacao != null)
        cartao([
          const Text(
            'Resultado da última simulação',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            '${simulacao!['quantidadeKg']} kg × R\$ ${simulacao!['precoPorKg']} por kg',
          ),
          const SizedBox(height: 16),
          linha('Mercadoria', simulacao!['mercadoriaCentavos'] as int),
          linha(
            'Taxa AgroSonar (1%)',
            simulacao!['taxaPlataformaCentavos'] as int,
          ),
          const Divider(),
          linha(
            'Total do comprador',
            simulacao!['totalCompradorCentavos'] as int,
          ),
          const SizedBox(height: 16),
          const Text(
            'Simulação sem frete. Não reserva estoque, cria pedido ou realiza cobrança.',
          ),
        ]),
    ],
  );

  String caminhoCobertura(String id) => '/api/v1/organizacoes/$id/cobertura';

  Future<void> carregarCobertura(String id) async {
    final lista = await api.call('GET', caminhoCobertura(id)) as List;
    tarifasEntrega = lista
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    organizacaoComCoberturaAberta = id;
  }

  int? centavos(String texto) {
    final valor = texto.trim();
    if (RegExp(r'^0([,.]0{1,2})?$').hasMatch(valor)) return 0;
    final convertido = numero(valor, 2);
    if (convertido == null || convertido > 100000000) return null;
    return (convertido * 100).round();
  }

  Future<void> salvarTarifa(String id) => executar(() async {
    final cidade = cidadeFrete.text.trim();
    final municipios = municipiosSonar ??= await Municipios.carregar();
    if (!cidade.contains('/') || municipios.buscar(cidade) == null) {
      preencher(
        cidadeFrete,
        'Informe uma cidade válida no formato município/UF.',
      );
    }
    final frete = centavos(valorFrete.text);
    if (frete == null || frete > 10000000) {
      preencher(
        valorFrete,
        'Informe o frete em reais. Use 0 para entrega grátis.',
      );
    }
    final minimo = minimoFrete.text.trim().isEmpty
        ? 0
        : centavos(minimoFrete.text);
    if (minimo == null)
      preencher(minimoFrete, 'Informe um mínimo válido em reais.');

    await api.call('PUT', caminhoCobertura(id), {
      'municipio': cidade,
      'freteCentavos': frete,
      'pedidoMinimoCentavos': minimo,
    });
    cidadeFrete.clear();
    valorFrete.clear();
    minimoFrete.clear();
    await carregarCobertura(id);
    mensagem = 'Tarifa de entrega salva.';
  });

  Future<void> removerTarifa(String id, String cidade) => executar(() async {
    await api.call(
      'DELETE',
      Uri(
        path: caminhoCobertura(id),
        queryParameters: {'municipio': cidade},
      ).toString(),
    );
    await carregarCobertura(id);
    mensagem = 'Município retirado da cobertura.';
  });

  Widget cobertura(Map<String, dynamic> org) {
    final id = org['id'] as String;
    final aberta = organizacaoComCoberturaAberta == id;
    return cartao([
      Text(
        'Cobertura de entrega',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text(
        'Cadastre o frete e o pedido mínimo por município para as suas ofertas com entrega.',
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: busy
            ? null
            : () => executar(() async {
                if (aberta) {
                  organizacaoComCoberturaAberta = null;
                } else {
                  cidadeFrete.clear();
                  valorFrete.clear();
                  minimoFrete.clear();
                  await carregarCobertura(id);
                }
              }),
        icon: Icon(aberta ? Icons.expand_less : Icons.local_shipping_outlined),
        label: Text(aberta ? 'Fechar cobertura' : 'Configurar cobertura'),
      ),
      if (aberta) ...[
        const SizedBox(height: 16),
        campo(cidadeFrete, 'Município atendido / UF', max: 120),
        campo(
          valorFrete,
          'Frete (R\$)',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        campo(
          minimoFrete,
          'Pedido mínimo (R\$) · opcional',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        FilledButton(
          onPressed: busy ? null : () => salvarTarifa(id),
          child: const Text('Salvar tarifa'),
        ),
        if (tarifasEntrega.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Nenhum município atendido cadastrado.'),
          ),
        for (final tarifa in tarifasEntrega)
          ListTile(
            title: Text(tarifa['municipio'] as String),
            subtitle: Text(
              'Frete ${reais(tarifa['freteCentavos'] as int)} · mínimo ${reais(tarifa['pedidoMinimoCentavos'] as int)}',
            ),
            onTap: busy
                ? null
                : () => setState(() {
                    cidadeFrete.text = tarifa['municipio'] as String;
                    valorFrete.text = ((tarifa['freteCentavos'] as int) / 100)
                        .toStringAsFixed(2);
                    minimoFrete.text =
                        ((tarifa['pedidoMinimoCentavos'] as int) / 100)
                            .toStringAsFixed(2);
                    cidadeFrete.selection = TextSelection.collapsed(
                      offset: cidadeFrete.text.length,
                    );
                    focos[cidadeFrete]?.requestFocus();
                  }),
            trailing: IconButton(
              tooltip: 'Remover município da cobertura',
              onPressed: busy
                  ? null
                  : () => removerTarifa(id, tarifa['municipio'] as String),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
      ],
    ]);
  }

  Future<void> abrirCotacao(Map<String, dynamic> oferta) async {
    final sessaoExpirada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DetalheOferta(
          oferta: oferta,
          api: api,
          municipioInicial: filtroMunicipio.text.trim(),
        ),
      ),
    );
    if (mounted && sessaoExpirada == true) {
      setState(() {
        limparSessao();
        mensagem = 'Sessão encerrada. Entre novamente.';
        mensagemErro = true;
      });
    }
  }

  Future<void> escolherPrecoCeasa() async {
    const referencias = [
      (produto: 'Abóbora', unidade: 'kg', centavos: 250),
      (produto: 'Alface lisa', unidade: 'unidade', centavos: 300),
      (produto: 'Banana prata de primeira', unidade: 'kg', centavos: 267),
      (produto: 'Laranja pera grande', unidade: 'kg', centavos: 140),
      (produto: 'Melancia', unidade: 'kg', centavos: 150),
    ];
    final referencia =
        await showModalBottomSheet<
          ({String produto, String unidade, int centavos})
        >(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Text(
                  'Referência de preços',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text('CEASA-BA · Atacado em Salvador · 13/11/2026'),
                const SizedBox(height: 8),
                const Text(
                  'Escolha um produto para preencher nome, unidade e preço. Você pode ajustar os valores antes de publicar.',
                ),
                const SizedBox(height: 8),
                for (final item in referencias)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.produto),
                    subtitle: Text(
                      '${reais(item.centavos)} por ${item.unidade}',
                    ),
                    trailing: const Icon(Icons.input),
                    onTap: () => Navigator.pop(context, item),
                  ),
              ],
            ),
          ),
        );
    if (!mounted || referencia == null) return;
    setState(() {
      produtoOferta.text = referencia.produto;
      unidadeOferta = referencia.unidade;
      precoOferta.text = (referencia.centavos / 100)
          .toStringAsFixed(2)
          .replaceAll('.', ',');
      pesoOferta.clear();
      campoPendente = null;
      mensagemErro = false;
      mensagemGuia = true;
      mensagem = 'Preço de referência preenchido. Revise antes de publicar.';
    });
  }

  Widget paginaOfertas() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      titulo(
        'Minhas ofertas',
        'Publique, edite e encerre as ofertas da sua organização.',
      ),
      if (selecionada case final org?
          when org['tipo'] != 'comprador' && org['papel'] == 'owner')
        cobertura(org),
      if (selecionada == null)
        cartao([
          const Text('Selecione uma organização para publicar ofertas.'),
          TextButton(
            onPressed: busy ? null : () => navegar(_Aba.organizacoes),
            child: const Text('Ir para organizações'),
          ),
        ])
      else if (selecionada!['tipo'] == 'comprador')
        cartao([
          const Text(
            'A organização selecionada está cadastrada como compradora. '
            'Selecione uma organização produtora para publicar ofertas.',
          ),
          TextButton(
            onPressed: busy ? null : () => navegar(_Aba.organizacoes),
            child: const Text('Trocar organização'),
          ),
        ])
      else
        cartao([
          Text(
            'Publicar por: ${selecionada!['nome']}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          campo(produtoOferta, 'Produto', max: 120),
          OutlinedButton.icon(
            onPressed: busy ? null : escolherPrecoCeasa,
            icon: const Icon(Icons.price_check_outlined),
            label: const Text('Usar preço da CEASA como base'),
          ),
          const SizedBox(height: 12),
          campo(
            quantidadeOferta,
            'Quantidade disponível',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            help: 'Até 3 casas decimais; sem separador de milhar.',
          ),
          DropdownButtonFormField<String>(
            key: ValueKey(unidadeOferta),
            initialValue: unidadeOferta,
            decoration: const InputDecoration(labelText: 'Unidade de venda'),
            items: const [
              'kg',
              'unidade',
              'caixa',
              'saco',
            ].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
            onChanged: busy
                ? null
                : (value) => setState(() => unidadeOferta = value!),
          ),
          const SizedBox(height: 16),
          campo(
            precoOferta,
            'Preço por unidade (R\$)',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            help: 'Ex.: 1,90 por kg ou por unidade de venda.',
          ),
          campo(
            pesoOferta,
            'Peso da caixa ou saco (gramas)',
            keyboard: TextInputType.number,
            help: 'Obrigatório para caixa e saco; não converte unidades.',
          ),
          campo(municipioOferta, 'Município', max: 120),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Aceita retirada pelo comprador'),
            value: permiteRetirada,
            onChanged: busy
                ? null
                : (value) => setState(() => permiteRetirada = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Aceita entrega'),
            value: permiteEntrega,
            onChanged: busy
                ? null
                : (value) => setState(() => permiteEntrega = value ?? false),
          ),
          if (ofertaEmEdicaoId != null) ...[
            OutlinedButton(
              onPressed: busy ? null : cancelarEdicao,
              child: const Text('Cancelar edição'),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: busy ? null : publicarOferta,
            icon: Icon(
              ofertaEmEdicaoId == null
                  ? Icons.add_shopping_cart_outlined
                  : Icons.save_outlined,
            ),
            label: Text(
              ofertaEmEdicaoId == null
                  ? 'Publicar oferta'
                  : 'Salvar alterações',
            ),
          ),
        ]),
      OutlinedButton.icon(
        onPressed: busy || selecionada == null ? null : carregarMinhasOfertas,
        icon: const Icon(Icons.refresh),
        label: const Text('Atualizar minhas ofertas'),
      ),
      for (final oferta in minhasOfertas)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(oferta['produto'] as String),
            subtitle: Text(
              '${oferta['quantidade']} ${oferta['unidade']} · '
              '${reais(oferta['precoCentavos'] as int)} por ${oferta['unidade']} · '
              '${oferta['municipio']}'
              '${oferta['pesoPorEmbalagemGramas'] == null ? '' : ' · ${oferta['pesoPorEmbalagemGramas']} g por embalagem'}\n'
              'Situação: ${oferta['situacao']}',
            ),
            isThreeLine: true,
            trailing: oferta['situacao'] == 'ativa'
                ? PopupMenuButton<String>(
                    enabled: !busy,
                    onSelected: (acao) {
                      if (acao == 'editar') prepararEdicao(oferta);
                      if (acao == 'encerrar')
                        encerrarOferta(oferta['id'] as String);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(
                        value: 'encerrar',
                        child: Text('Encerrar oferta'),
                      ),
                    ],
                  )
                : const Icon(Icons.check_circle_outline),
          ),
        ),
      if (minhasOfertas.isEmpty && selecionada != null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Nenhuma oferta carregada. Toque em “Atualizar minhas ofertas” para consultar.',
          ),
        ),
      const SizedBox(height: 12),
      const Text(
        'O estoque é reservado quando você aceita um pedido recebido.',
      ),
    ],
  );

  Widget paginaRadar() => Explorar(
    chaveResultados: resultadosSonar,
    produto: campo(
      filtroProduto,
      'Produto (opcional)',
      acao: IconButton(
        tooltip: 'Buscar ofertas',
        onPressed: busy ? null : buscarRadar,
        icon: const Icon(Icons.search),
      ),
      max: 120,
      ocultarContador: true,
      espacoInferior: 12,
      onChanged: (_) => setState(limparRadar),
      onSubmitted: (_) => buscarRadar(),
    ),
    municipio: campo(
      filtroMunicipio,
      'Município de origem / UF',
      max: 120,
      ocultarContador: true,
      espacoInferior: 2,
      onSubmitted: (_) => buscarRadar(),
      onChanged: (_) => setState(() {
        origemGps = null;
        limparRadar();
      }),
    ),
    gpsAtivo: origemGps != null,
    raioKm: raioSonarKm,
    exibirRadar: mostrarRadar,
    busy: busy,
    consultado: radarConsultado,
    ofertas: [
      for (final oferta in ofertasRadar)
        if ((oferta['distanciaKm'] as double) <= raioSonarKm) oferta,
    ],
    cidades: [
      if (referenciaRegional case final origem?)
        for (final cidade in cidadesNoRadar)
          if (cidade.km! <= raioSonarKm)
            Offset(origem.rumoPara(cidade.ponto), cidade.km!),
    ],
    aoUsarGps: usarGps,
    aoEscolherCidade: escolherCidade,
    aoMudarRaio: (raio) => setState(() => raioSonarKm = raio),
    aoAlternarRadar: (radar) => setState(() => mostrarRadar = radar),
    aoAbrirOferta: abrirCotacao,
  );

  void navegar(_Aba destino) {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      aba = destino;
      simuladorAberto = false;
      campoPendente = null;
      mensagemAtencao = false;
      mensagem = null;
    });
  }

  void sessaoPedidosExpirada() {
    setState(() {
      limparSessao();
      mensagemErro = true;
      mensagem = 'Sessão encerrada. Entre novamente.';
    });
  }

  Widget paginaVender() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton.icon(
        onPressed: busy ? null : () => navegar(_Aba.organizacoes),
        icon: const Icon(Icons.groups_outlined),
        label: const Text('Organizações'),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: busy
              ? null
              : () => setState(() {
                  simuladorAberto = !simuladorAberto;
                  campoPendente = null;
                  mensagem = null;
                }),
          icon: Icon(
            simuladorAberto ? Icons.arrow_back : Icons.calculate_outlined,
          ),
          label: Text(
            simuladorAberto ? 'Voltar para ofertas' : 'Simular venda',
          ),
        ),
      ),
      if (simuladorAberto) simular() else paginaOfertas(),
    ],
  );

  Widget linha(String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      spacing: 20,
      runSpacing: 4,
      children: [
        Text(label),
        Text(
          reais(value),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );

  Widget conta() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      titulo('Minha conta', 'Seus dados de acesso ao AgroSonar.'),
      cartao([
        Text(
          perfil?['nome'] ?? '',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(perfil?['email'] ?? ''),
        const SizedBox(height: 16),
        Text(
          selecionada == null
              ? 'Nenhuma organização selecionada.'
              : 'Organização: ${selecionada!['nome']}',
        ),
      ]),
      const Text(
        'Nesta primeira versão, será necessário entrar novamente ao fechar o aplicativo.',
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: busy ? null : sair,
        icon: const Icon(Icons.logout),
        label: const Text('Sair da conta'),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Image.asset('assets/agrosonar.png', width: 34, height: 34),
          const SizedBox(width: 9),
          const Text(
            'AgroSonar',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (busy) const LinearProgressIndicator(),
          if (mensagem != null && campoPendente == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: AvisoStatus(
                texto: mensagem!,
                status: mensagemErro
                    ? StatusAviso.erro
                    : mensagemAtencao
                    ? StatusAviso.atencao
                    : mensagemGuia
                    ? StatusAviso.informacao
                    : StatusAviso.sucesso,
              ),
            ),
          Expanded(
            child: perfil != null && aba == _Aba.pedidos
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: PaginaPedidos(
                        api: api,
                        aoExpirarSessao: sessaoPedidosExpirada,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    key: PageStorageKey((perfil != null, aba, simuladorAberto)),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: restaurandoSessao
                            ? const Padding(
                                padding: EdgeInsets.all(48),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            : perfil == null
                            ? login()
                            : switch (aba) {
                                _Aba.explorar => paginaRadar(),
                                _Aba.pedidos => const SizedBox.shrink(),
                                _Aba.vender => paginaVender(),
                                _Aba.organizacoes => orgs(),
                                _Aba.conta => conta(),
                              },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: perfil == null
        ? null
        : NavigationBar(
            selectedIndex: aba == _Aba.organizacoes
                ? _Aba.vender.index
                : aba.index,
            onDestinationSelected: busy
                ? null
                : (value) => navegar(_Aba.values[value]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Explorar',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Pedidos',
              ),
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Vender',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Conta',
              ),
            ],
          ),
  );
}
