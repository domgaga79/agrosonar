# Arquitetura do cliente AgroSonar

Aplicativo Flutter Android/Web para explorar ofertas agrícolas por cidade, raio e localização, com cotação de retirada ou entrega. Este repositório contém o **cliente**, não o código da API hospedada separadamente.

```mermaid
flowchart LR
  U[Usuário Android ou navegador] --> F[Flutter]
  F --> E[Exploração e radar]
  F --> S[Localização e sessão]
  E --> C[Cliente HTTP]
  S --> C
  C -->|HTTPS REST| A[API AgroSonar externa]
  F --> L[SharedPreferences]
  E --> D[Municípios nos assets]
```

| Componente | Responsabilidade |
|---|---|
| [main.dart](../lib/main.dart) | Inicialização e fluxo de interface/sessão |
| [api.dart](../lib/api.dart) | Cliente HTTP, URL configurável em build e tratamento de comunicação |
| [explorar.dart](../lib/explorar.dart) | Exploração de ofertas |
| [sonar_grafico.dart](../lib/sonar_grafico.dart) | Apresentação do radar |
| [detalhe_oferta.dart](../lib/detalhe_oferta.dart) | Detalhes da oferta |
| [pedidos.dart](../lib/pedidos.dart) | Fluxo de pedidos |
| [municipios.dart](../lib/municipios.dart) | Dados municipais |
| [tests](../test/) | Testes automatizados do cliente |

## Desenvolvimento e validação sem produção

Flutter 3.44.0 é a versão usada pelo CI. Na raiz do clone:

```bash
flutter pub get
flutter test
flutter analyze
flutter build web --release --dart-define=API_URL=https://api.example.invalid
```

A URL fictícia permite validar a compilação, não uma demonstração funcional. Para testar o cliente manualmente, informe uma URL HTTPS de API de homologação autorizada no argumento API_URL e configure as origens CORS desse ambiente. Não inicie testes externos contra produção sem autorização. O teste Python em test/integracao é separado e consulta a API remota.

## Limites e decisões

- O cliente depende do contrato REST; disponibilidade, autenticação e armazenamento do servidor pertencem à API externa.
- Dados de localização exigem permissões adequadas no dispositivo/navegador; a compilação não comprova GPS real, CORS ou funcionamento offline.
- A assinatura Android e os arquivos de credenciais não pertencem ao repositório.
- [CI aprovado](https://github.com/domgaga79/agrosonar/actions/runs/50427962118): 15 testes, build Web e análise estática.
- Consulte o [README](../README.md) para os comandos Android e os requisitos da assinatura.
