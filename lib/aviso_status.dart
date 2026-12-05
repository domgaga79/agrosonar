import 'package:flutter/material.dart';

enum StatusAviso { sucesso, informacao, atencao, erro }

class AvisoStatus extends StatelessWidget {
  const AvisoStatus({super.key, required this.texto, required this.status});

  final String texto;
  final StatusAviso status;

  @override
  Widget build(BuildContext context) {
    final (fundo, tinta, icone, rotulo) = switch (status) {
      StatusAviso.sucesso => (
        const Color(0xffdcf3e3),
        const Color(0xff155438),
        Icons.check_circle_outline,
        'Sucesso',
      ),
      StatusAviso.informacao => (
        const Color(0xffe4f1fd),
        const Color(0xff204e76),
        Icons.info_outline,
        'Informação',
      ),
      StatusAviso.atencao => (
        const Color(0xffffefcc),
        const Color(0xff674300),
        Icons.warning_amber_rounded,
        'Atenção',
      ),
      StatusAviso.erro => (
        const Color(0xffffe7e6),
        const Color(0xff842222),
        Icons.error_outline,
        'Erro',
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tinta.withValues(alpha: .30)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: tinta, semanticLabel: rotulo),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(color: tinta, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
