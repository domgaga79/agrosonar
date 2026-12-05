import 'package:flutter/material.dart';

import 'agro_theme.dart';
import 'api.dart';
import 'aviso_status.dart';
import 'sonar_grafico.dart';

class Explorar extends StatelessWidget {
  const Explorar({
    super.key,
    required this.chaveResultados,
    required this.produto,
    required this.municipio,
    required this.gpsAtivo,
    required this.raioKm,
    required this.exibirRadar,
    required this.busy,
    required this.consultado,
    required this.ofertas,
    required this.cidades,
    required this.aoUsarGps,
    required this.aoEscolherCidade,
    required this.aoBuscar,
    required this.aoMudarRaio,
    required this.aoAlternarRadar,
    required this.aoAbrirOferta,
  });

  final Key chaveResultados;
  final Widget produto;
  final Widget municipio;
  final bool gpsAtivo, exibirRadar, busy, consultado;
  final int raioKm;
  final List<Map<String, dynamic>> ofertas;
  final List<Offset> cidades;
  final VoidCallback aoUsarGps, aoEscolherCidade, aoBuscar;
  final ValueChanged<int> aoMudarRaio;
  final ValueChanged<bool> aoAlternarRadar;
  final ValueChanged<Map<String, dynamic>> aoAbrirOferta;

  Future<void> escolherOferta(BuildContext context, List<int> indices) async {
    final oferta = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Ofertas neste ponto',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: indices.length,
                itemBuilder: (context, index) {
                  final item = ofertas[indices[index]];
                  return ListTile(
                    title: Text(item['produto'] as String),
                    subtitle: Text(
                      '${reais(item['precoCentavos'] as int)} / ${item['unidade']}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (context.mounted && oferta != null) aoAbrirOferta(oferta);
  }

  void abrirGuia(BuildContext context) {
    const etapas = [
      (
        'Escolha a origem',
        'Use o GPS para buscar perto de você. Se preferir, toque em Cidades da região ou informe o município e a UF.',
      ),
      (
        'Defina o alcance',
        'Use o GPS ou escolha uma cidade, selecione o raio, informe um produto se quiser e toque em Buscar ofertas.',
      ),
      (
        'Abra uma oferta',
        'Toque em um ponto dourado no radar ou em Ver oferta na lista. Nos detalhes, você pode cotar entrega ou retirada.',
      ),
    ];
    var etapa = 0;
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizar) => AlertDialog(
          scrollable: true,
          title: Text(etapas[etapa].$1),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Etapa ${etapa + 1} de ${etapas.length}'),
              const SizedBox(height: 8),
              AvisoStatus(
                texto: etapas[etapa].$2,
                status: StatusAviso.informacao,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
            if (etapa > 0)
              TextButton(
                onPressed: () => atualizar(() => etapa--),
                child: const Text('Voltar'),
              ),
            TextButton(
              onPressed: etapa == etapas.length - 1
                  ? () => Navigator.pop(context)
                  : () => atualizar(() => etapa++),
              child: Text(etapa == etapas.length - 1 ? 'Concluir' : 'Avançar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Encontre ofertas perto de você',
                style: text.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: 'Como usar o Sonar',
              onPressed: () => abrirGuia(context),
              icon: const Icon(Icons.help_outline, color: agroGreen),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: agroOutline),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      gpsAtivo ? Icons.gps_fixed : Icons.location_on_outlined,
                      size: 20,
                      color: agroGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        gpsAtivo
                            ? 'Localização atual selecionada'
                            : 'Localização da busca',
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                municipio,
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    TextButton.icon(
                      onPressed: busy ? null : aoUsarGps,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('Usar minha localização'),
                    ),
                    TextButton.icon(
                      onPressed: busy ? null : aoEscolherCidade,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Cidades da região'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        produto,
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: busy ? null : aoBuscar,
          icon: const Icon(Icons.search),
          label: const Text('Buscar ofertas'),
        ),
        const SizedBox(height: 22),
        Row(
          key: chaveResultados,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text('Ofertas na região', style: text.titleLarge)),
            const SizedBox(width: 8),
            SegmentedButton<bool>(
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Radar')),
                ButtonSegment(value: false, label: Text('Lista')),
              ],
              selected: {exibirRadar},
              onSelectionChanged: busy
                  ? null
                  : (selecao) => aoAlternarRadar(selecao.single),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (exibirRadar)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
            decoration: BoxDecoration(
              color: const Color(0xff061b17),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                SonarGrafico(
                  raioKm: raioKm,
                  cidades: cidades,
                  pontos: [
                    for (final oferta in ofertas)
                      Offset(
                        oferta['rumo'] as double,
                        oferta['distanciaKm'] as double,
                      ),
                  ],
                  rotulosOfertas: [
                    for (final oferta in ofertas) oferta['produto'] as String,
                  ],
                  aoTocarOferta: busy
                      ? null
                      : (indice) => aoAbrirOferta(ofertas[indice]),
                  aoTocarGrupo: busy
                      ? null
                      : (indices) => escolherOferta(context, indices),
                ),
                const Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 18,
                  runSpacing: 6,
                  children: [
                    _Legenda(
                      label: 'Oferta',
                      icon: Icons.circle,
                      cor: Color(0xff795415),
                    ),
                    _Legenda(
                      label: 'Sede municipal',
                      icon: Icons.square_outlined,
                      cor: Color(0xff8ad8ff),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Text('Raio de busca', style: text.titleSmall)),
            Text('$raioKm km', style: text.titleSmall),
          ],
        ),
        Semantics(
          label: 'Raio de busca',
          child: Slider(
            value: raioKm.toDouble(),
            min: 5,
            max: 50,
            divisions: 9,
            semanticFormatterCallback: (valor) =>
                '${valor.round()} quilômetros',
            onChanged: busy ? null : (valor) => aoMudarRaio(valor.round()),
          ),
        ),
        if (!consultado || ofertas.isEmpty)
          _EstadoBusca(
            titulo: !consultado
                ? 'Comece pela localização'
                : 'Nenhuma oferta em até $raioKm km',
            descricao: !consultado
                ? 'Use o GPS ou escolha uma cidade para encontrar ofertas na região.'
                : 'Aumente o raio ou busque por outro produto.',
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              '${ofertas.length} ${ofertas.length == 1 ? 'oferta' : 'ofertas'} em até $raioKm km',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (exibirRadar) ...[
            const SizedBox(height: 2),
            const Text(
              'Toque em um ponto dourado para ver a oferta.',
              style: TextStyle(color: agroMuted),
            ),
          ],
          const SizedBox(height: 10),
          for (final oferta in ofertas)
            _CartaoOferta(
              key: ValueKey(oferta['id']),
              oferta: oferta,
              onTap: busy ? null : () => aoAbrirOferta(oferta),
            ),
          const Text(
            'Distância aproximada em linha reta até a sede municipal.',
            style: TextStyle(fontSize: 12, color: agroMuted),
          ),
        ],
      ],
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.label, required this.icon, required this.cor});

  final String label;
  final IconData icon;
  final Color cor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: cor),
      const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(color: Color(0xffe5f5ee), fontSize: 12),
      ),
    ],
  );
}

class _EstadoBusca extends StatelessWidget {
  const _EstadoBusca({required this.titulo, required this.descricao});

  final String titulo, descricao;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xffedf3eb),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.travel_explore, color: agroGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(descricao, style: const TextStyle(color: agroMuted)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CartaoOferta extends StatelessWidget {
  const _CartaoOferta({super.key, required this.oferta, required this.onTap});

  final Map<String, dynamic> oferta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final km = (oferta['distanciaKm'] as double)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    final unidade = oferta['unidade'] as String;

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: agroOutline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xffe7f2e9),
                  foregroundColor: agroGreen,
                  child: Icon(Icons.agriculture_outlined),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        oferta['produto'] as String,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        oferta['organizacao'] as String,
                        style: const TextStyle(color: agroMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                text: reais(oferta['precoCentavos'] as int),
                style: text.titleLarge?.copyWith(color: agroGreen),
                children: [
                  TextSpan(
                    text: ' / $unidade',
                    style: text.bodyMedium?.copyWith(color: agroMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            _MetadadoOferta(
              icone: Icons.location_on_outlined,
              texto: '${oferta['municipio']} · $km km da origem',
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                if (oferta['permiteEntrega'] == true)
                  const _MetadadoOferta(
                    icone: Icons.local_shipping_outlined,
                    texto: 'Entrega',
                  ),
                if (oferta['permiteRetirada'] == true)
                  const _MetadadoOferta(
                    icone: Icons.storefront_outlined,
                    texto: 'Retirada',
                  ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onTap,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward, size: 17),
              label: const Text('Ver oferta'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadadoOferta extends StatelessWidget {
  const _MetadadoOferta({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icone, size: 16, color: agroMuted),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          texto,
          style: const TextStyle(fontSize: 13, color: agroMuted),
        ),
      ),
    ],
  );
}
