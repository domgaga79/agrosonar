# AgroSonar

Aplicativo Flutter para Android e Web, versão **0.5.6 (código 13)**. O site público é publicado em `https://agrosonar.site` e consome a API em `https://api.agroradar.org`.

Aplicativo Flutter para descobrir ofertas agrícolas por cidade, localização e raio, e cotar entrega ou retirada.

## Gerar o APK no Windows

Instale o Flutter, JDK 21 e Android SDK 36. Depois de extrair o ZIP, abra o PowerShell na pasta que contém o `pubspec.yaml`.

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
