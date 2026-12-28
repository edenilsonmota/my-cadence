# Configuração do Google Cloud (sincronização pelo Drive)

O My Cadence guarda os dados na pasta privada do app no Google Drive da pessoa (`appDataFolder`, escopo
`drive.appdata`). Para o login funcionar, o app precisa de um projeto no Google Cloud com clientes OAuth.
Os IDs de cliente **não são segredos**, mas ficam fora do repositório, em `config/google.json` (ignorado pelo git).

Sem essa configuração o app funciona normalmente: a conta aparece como "não configurada" e o backup manual em
JSON continua disponível.

## 1. Projeto e API

1. Acesse <https://console.cloud.google.com> e crie o projeto **My Cadence**.
2. Em **APIs e serviços → Biblioteca**, ative a **Google Drive API** e a **Google Calendar API** (esta só para mostrar
   os eventos do Google Agenda, sem alterar nada lá).

## 2. Tela de consentimento OAuth

Em **APIs e serviços → Tela de consentimento OAuth** (ou "Google Auth Platform"):

1. Tipo de usuário: **Externo**.
2. Nome do app: **My Cadence**; e-mail de suporte e de contato do desenvolvedor: o seu.
3. Escopos (Acesso aos dados → Adicionar escopos):
   - `.../auth/drive.appdata` (ver, criar e excluir os próprios dados de configuração no Google Drive);
   - `.../auth/calendar.readonly` (ver as agendas e os eventos; o app só pede ao ligar "Sincronizar Google Agenda");
   - `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile`.
4. Branding: página inicial = o repositório no GitHub, política de privacidade = link para
   `docs/PRIVACIDADE.md` no GitHub, domínio autorizado `github.com`.
5. **Publique como "Em produção"** (Público-alvo → Publicar app). Em modo de teste só os usuários de teste
   entram e o login pode expirar a cada 7 dias. O escopo da agenda é tratado pelo Google como sensível: sem pedir a
   verificação, quem liga a agenda vê antes a tela "O Google não verificou este app" (Avançado → Acessar). Para uso
   pessoal, basta seguir por ela.

## 3. Clientes OAuth (Credenciais → Criar credenciais → ID do cliente OAuth)

### Web (obrigatório: é o `serverClientId` do Android)
- Tipo: **Aplicativo da Web**, nome "My Cadence (web)". Não precisa de URLs.
- Copie o **ID do cliente** (termina em `.apps.googleusercontent.com`).

### Android
- Tipo: **Android**, pacote **`com.nextinfor.mycadence`**.
- **SHA-1 da chave debug**:
  ```bash
  keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey \
    -storepass android -keypass android | grep SHA1
  ```
  (ou `cd android && ./gradlew signingReport`).
- Crie **outro** cliente Android com o SHA-1 da chave de release (`docs/RELEASE.md`):
  `keytool -list -v -keystore ~/keys/my-cadence-release.jks -alias cadence | grep SHA1`.
  Os APKs do GitHub Actions são assinados com ela.
- O ID deste cliente não vai para o app: o Google só confere pacote + SHA-1.

### Computador (Linux e Windows)
- Tipo: **App para computador**, nome "My Cadence (computador)".
- Crie **no mesmo projeto** dos outros: a pasta privada do Drive é do projeto. Em outro projeto, o computador
  veria uma pasta vazia.
- Copie o **ID do cliente** e a **chave secreta** para `GOOGLE_DESKTOP_CLIENT_ID` e `GOOGLE_DESKTOP_CLIENT_SECRET`.
  Em programas de computador o Google não trata essa chave como segredo de verdade (ela vai dentro do programa),
  mas ela fica fora do repositório do mesmo jeito.
- Se a tela de consentimento estiver "Em teste", o login do computador vence a cada 7 dias: publique (passo 2).

### iOS (quando houver build iOS)
- Tipo: **iOS**, bundle **`com.nextinfor.mycadence`**. Guarde o ID do cliente iOS e o "iOS URL scheme"
  (ID invertido) para o `Info.plist`, seguindo o README do `google_sign_in_ios`.

## 4. Ligar no app

```bash
cp config/google.example.json config/google.json
# edite config/google.json:
#   GOOGLE_SERVER_CLIENT_ID = ID do cliente Web
#   GOOGLE_IOS_CLIENT_ID    = ID do cliente iOS (pode ficar vazio no Android)
#   GOOGLE_DESKTOP_CLIENT_ID e GOOGLE_DESKTOP_CLIENT_SECRET = cliente "App para computador"
flutter run --dart-define-from-file=config/google.json
flutter build apk --dart-define-from-file=config/google.json
```

Os APKs distribuídos saem do GitHub Actions (`docs/RELEASE.md`), com o ID do cliente Web no secret
`GOOGLE_SERVER_CLIENT_ID`.

No VS Code, acrescente `"args": ["--dart-define-from-file=config/google.json"]` na configuração de execução.

## Problemas comuns

- **"O acesso ao Google Agenda ainda não foi ativado no projeto"**: falta ativar a Google Calendar API (passo 1). Depois de
  ativar, pode levar alguns minutos.

- **"canceled" logo depois de escolher a conta** ou `clientConfigurationError`: SHA-1 ou pacote errado no
  cliente Android, ou `GOOGLE_SERVER_CLIENT_ID` não é o do cliente **Web**.
- **Funciona em debug e não em release**: falta o cliente Android com o SHA-1 da chave de release.
- **Login pede de novo toda semana**: a tela de consentimento ainda está em modo de teste.
