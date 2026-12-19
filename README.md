# AgroSonar

Aplicativo Flutter para Android e Web, versão **0.5.6 (código 14)**. O site público é publicado em `https://agrosonar.site` e consome a API em `https://api.agroradar.org`.

O aplicativo permite descobrir ofertas agrícolas por cidade, localização e raio de busca, e cotar entrega ou retirada.

## Tecnologias e componentes

- Flutter e Dart (Android e Web).
- Geolocator para localização; HTTP para integração REST; Shared Preferences para persistência local.
- Dados de municípios incluídos nos assets, com licença própria.
- API AgroSonar hospedada separadamente; este repositório documenta o cliente Flutter.

## Executar ou compilar para Web

Na raiz do projeto, após configurar o Flutter:

```bash
flutter pub get
flutter run -d chrome --dart-define=API_URL=https://api.agroradar.org
flutter build web --release --dart-define=API_URL=https://api.agroradar.org
```

A saída da compilação Web fica em `build/web/`. Revise a configuração de hospedagem e a comunicação com a API em ambiente de teste antes de publicar.

## Gerar o APK no Windows

Instale o Flutter, JDK 21 e Android SDK 36. Abra o PowerShell na pasta que contém o `pubspec.yaml`.

```powershell
flutter doctor -v
flutter pub get
flutter build apk --release --dart-define=API_URL=https://api.agroradar.org
```

O arquivo gerado fica em `build/app/outputs/flutter-apk/app-release.apk`. O Android exige que uma atualização tenha a mesma assinatura do APK instalado.

## Rodar os testes

```powershell
flutter test
python test/integracao/catalogo_demo_test.py
```

Os testes Flutter simulam o GPS e a API. Os testes de integração consultam o catálogo demonstrativo da API em produção.

## Assinatura Android

O APK gerado pelo comando acima usa a assinatura de desenvolvimento do ambiente para instalação direta. Para distribuição no Google Play, configure a chave de upload em `android/key.properties` com `storeFile`, `storePassword`, `keyAlias` e `keyPassword`. Mantenha esse arquivo e a keystore fora do Git. Ative `ORG_GRADLE_PROJECT_playRelease` durante a compilação do AAB.

```powershell
$env:ORG_GRADLE_PROJECT_playRelease = 'true'
flutter build appbundle --release --dart-define=API_URL=https://api.agroradar.org
Remove-Item Env:ORG_GRADLE_PROJECT_playRelease
```

O AAB fica em `build/app/outputs/bundle/release/app-release.aab`.

## Portfólio

[Aplicação Web](https://agrosonar.site) · [Catálogo Bacuri Digital](https://github.com/domgaga79/bacuri-sistemas)
