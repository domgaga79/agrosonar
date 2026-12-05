import 'dart:math' as math;

import 'package:flutter/material.dart';

class SonarGrafico extends StatefulWidget {
  const SonarGrafico({
    super.key,
    required this.raioKm,
    required this.pontos,
    required this.cidades,
    this.rotulosOfertas = const [],
    this.aoTocarOferta,
    this.aoTocarGrupo,
  });

  final int raioKm;
  // Os pontos são pares de rumo em radianos e distância em quilômetros.
  final List<Offset> pontos;
  final List<Offset> cidades;
  final List<String> rotulosOfertas;
  final ValueChanged<int>? aoTocarOferta;
  final ValueChanged<List<int>>? aoTocarGrupo;

  @override
  State<SonarGrafico> createState() => _SonarGraficoState();
}

const _ouro = Color(0xffddb561);
const sonarCidade = Color(0xff145a4d);
const sonarFundo = Color(0xffb9e4c5);
const _fundo = Color(0xff102d26);
const _radarFundo = Color(0xff08251f);
const _radarBorda = Color(0xff39deae);
const _radarCidade = Color(0xff8ad8ff);

class _SonarGraficoState extends State<SonarGrafico>
    with SingleTickerProviderStateMixin {
  late final AnimationController _varredura = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  bool _forcarVarredura = false;

  bool _movimentoReduzido(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) && !_forcarVarredura;

  bool get _interativo =>
      widget.aoTocarOferta != null || widget.aoTocarGrupo != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_movimentoReduzido(context)) {
      _varredura.stop();
    } else if (!_varredura.isAnimating) {
      _varredura.repeat();
    }
  }

  void _alternarVarredura() {
    setState(() => _forcarVarredura = !_forcarVarredura);
    if (_forcarVarredura || !MediaQuery.disableAnimationsOf(context)) {
      _varredura.repeat();
    } else {
      _varredura.stop();
    }
  }

  @override
  void dispose() {
    _varredura.dispose();
    super.dispose();
  }

  void _abrir(List<int> grupo) {
    if (widget.aoTocarGrupo case final abrirGrupo?
        when grupo.length > 1 || widget.aoTocarOferta == null) {
      abrirGrupo(List.unmodifiable(grupo));
    } else {
      widget.aoTocarOferta?.call(grupo.first);
    }
  }

  String _rotulo(List<int> grupo) {
    if (grupo.length > 1 && widget.aoTocarGrupo != null) {
      return '${grupo.length} ofertas neste ponto';
    }
    final indice = grupo.first;
    return indice < widget.rotulosOfertas.length
        ? widget.rotulosOfertas[indice]
        : 'Oferta ${indice + 1}';
  }

  void _tocar(Map<Offset, List<int>> marcadores, Offset toque) {
    List<int>? selecionado;
    var distanciaMinima = 24.0 * 24.0;
    for (final marcador in marcadores.entries) {
      final distancia = (marcador.key - toque).distanceSquared;
      if (distancia < distanciaMinima) {
        selecionado = marcador.value;
        distanciaMinima = distancia;
      }
    }
    if (selecionado != null) _abrir(selecionado);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: LayoutBuilder(
      builder: (context, limites) {
        final movimentoReduzidoSistema =
            MediaQuery.disableAnimationsOf(context);
        final movimentoReduzido = _movimentoReduzido(context);
        final tamanho = Size(
          limites.maxWidth,
          (limites.maxWidth * .84).clamp(188.0, 320.0),
        );
        final centro = tamanho.center(Offset.zero);
        final raio = math.max(0.0, tamanho.shortestSide / 2 - 29);
        Offset projetar(Offset ponto) {
          final distancia = raio * ponto.dy / widget.raioKm;
          return centro +
              Offset(
                math.sin(ponto.dx) * distancia,
                -math.cos(ponto.dx) * distancia,
              );
        }

        final marcadores = <Offset, List<int>>{};
        for (final (indice, ponto) in widget.pontos.indexed) {
          marcadores.putIfAbsent(projetar(ponto), () => []).add(indice);
        }

        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: 'Sonar com raio de ${widget.raioKm} quilômetros',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: _interativo && marcadores.isNotEmpty
                ? (evento) => _tocar(marcadores, evento.localPosition)
                : null,
            child: RepaintBoundary(
              child: SizedBox.fromSize(
                size: tamanho,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SonarPainter(
                          _varredura,
                          centro,
                          raio,
                          widget.cidades.map(projetar).toList(),
                          marcadores,
                          movimentoReduzido,
                        ),
                      ),
                    ),
                    if (_interativo)
                      for (final marcador in marcadores.entries)
                        Positioned.fromRect(
                          rect: Rect.fromCenter(
                            center: marcador.key,
                            width: 48,
                            height: 48,
                          ),
                          child: Semantics(
                            container: true,
                            button: true,
                            label: _rotulo(marcador.value),
                            onTap: () => _abrir(marcador.value),
                            child: const SizedBox.expand(),
                          ),
                        ),
                    if (movimentoReduzidoSistema)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton(
                          tooltip: _forcarVarredura
                              ? 'Desativar varredura animada'
                              : 'Ativar varredura animada',
                          visualDensity: VisualDensity.compact,
                          style: IconButton.styleFrom(
                            backgroundColor: _radarFundo.withValues(
                              alpha: .88,
                            ),
                            foregroundColor: _radarBorda,
                          ),
                          onPressed: _alternarVarredura,
                          icon: Icon(
                            _forcarVarredura
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _SonarPainter extends CustomPainter {
  _SonarPainter(
    this.varredura,
    this.centro,
    this.raio,
    this.cidades,
    this.marcadores,
    this.movimentoReduzido,
  ) : super(repaint: movimentoReduzido ? null : varredura);

  final Animation<double> varredura;
  final Offset centro;
  final double raio;
  final List<Offset> cidades;
  final Map<Offset, List<int>> marcadores;
  final bool movimentoReduzido;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final borda = RRect.fromRectAndRadius(area, const Radius.circular(22));
    canvas.drawRRect(
      borda,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xff104438), _radarFundo, Color(0xff041914)],
          stops: [0, .66, 1],
          radius: .76,
        ).createShader(area),
    );
    canvas.drawRRect(
      borda.deflate(.5),
      Paint()
        ..color = _radarBorda.withValues(alpha: .42)
        ..style = PaintingStyle.stroke,
    );
    final grade = Paint()
      ..color = _radarBorda.withValues(alpha: .30)
      ..style = PaintingStyle.stroke;
    for (var anel = 1; anel <= 4; anel++) {
      canvas.drawCircle(centro, raio * anel / 4, grade);
    }
    canvas.drawLine(centro - Offset(raio, 0), centro + Offset(raio, 0), grade);
    canvas.drawLine(centro - Offset(0, raio), centro + Offset(0, raio), grade);
    for (var marca = 0; marca < 24; marca++) {
      final angulo = marca * math.pi / 12;
      final rumo = Offset(math.cos(angulo), math.sin(angulo));
      final comprimento = marca.isEven ? 4.0 : 2.0;
      canvas.drawLine(
        centro + rumo * raio,
        centro + rumo * (raio + comprimento),
        grade,
      );
    }

    const bussola = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );
    final ext = raio + 16;
    for (final (letra, deslocamento) in [
      ('N', Offset(0, -ext)),
      ('L', Offset(ext, 0)),
      ('S', Offset(0, ext)),
      ('O', Offset(-ext, 0)),
    ]) {
      final posicao = centro + deslocamento;
      canvas.drawCircle(posicao, 11, Paint()..color = const Color(0xff0c4b40));
      _texto(canvas, letra, posicao, bussola);
    }

    final fase = movimentoReduzido ? 0.0 : varredura.value;
    if (!movimentoReduzido) {
      final angulo = fase * math.pi * 2 - math.pi / 2;
      const abertura = .82;
      final disco = Rect.fromCircle(center: Offset.zero, radius: raio);
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(angulo - abertura);
      canvas.drawArc(
        disco,
        0,
        abertura,
        true,
        Paint()
          ..shader = SweepGradient(
            endAngle: abertura,
            colors: [Colors.transparent, _radarBorda.withValues(alpha: .30)],
          ).createShader(disco),
      );
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(abertura) * raio, math.sin(abertura) * raio),
        Paint()
          ..color = _radarBorda.withValues(alpha: .88)
          ..strokeWidth = 1.4,
      );
      canvas.restore();
    }

    final sede = Paint()
      ..color = _radarCidade.withValues(alpha: .90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final cidade in cidades) {
      canvas.drawRect(
        Rect.fromCenter(center: cidade, width: 6, height: 6),
        sede,
      );
    }
    canvas.drawCircle(centro, 7, sede);
    canvas.drawCircle(centro, 2.5, Paint()..color = _radarBorda);

    final pulso = (1 + math.sin(fase * math.pi * 8)) / 2;
    final halo = Paint()..color = _ouro.withValues(alpha: .38 - pulso * .20);
    final ponto = Paint()..color = _ouro;
    for (final marcador in marcadores.entries) {
      final quantidade = marcador.value.length;
      final tamanho = quantidade > 1 ? 9.0 : 5.0;
      canvas.drawCircle(marcador.key, tamanho + 4 + pulso * 6, halo);
      canvas.drawCircle(marcador.key, tamanho + 1.5, Paint()..color = _fundo);
      canvas.drawCircle(marcador.key, tamanho, ponto);
      if (quantidade > 1) {
        _texto(
          canvas,
          quantidade > 99 ? '99+' : '$quantidade',
          marcador.key,
          TextStyle(
            color: _fundo,
            fontWeight: FontWeight.w800,
            fontSize: quantidade > 99 ? 8 : 10,
          ),
        );
      }
    }
  }

  void _texto(Canvas canvas, String texto, Offset centro, TextStyle estilo) {
    final pintura = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: TextDirection.ltr,
    )..layout();
    pintura.paint(
      canvas,
      centro - Offset(pintura.width / 2, pintura.height / 2),
    );
    pintura.dispose();
  }

  @override
  bool shouldRepaint(covariant _SonarPainter anterior) =>
      anterior.centro != centro ||
      anterior.raio != raio ||
      anterior.cidades != cidades ||
      anterior.marcadores != marcadores ||
      anterior.movimentoReduzido != movimentoReduzido;
}
