# My Cadence

App pessoal de organização para Android, offline-first, que junta num lugar só:

- **Tarefas** e subtarefas, com o dia no topo da lista, com rotinas recorrentes (não acumulativas por padrão, com histórico completo pesquisável e editável), intervalo de horário (`início – fim`), modelos de tarefa, tags gerenciáveis, Lixeira para restaurar exclusões e lembretes com alarme;
- **Pomodoro** ligado às tarefas, com registro manual de tempo e metas diárias opcionais;
- **Agenda** com visões de dia, semana e mês, arrastando os blocos;
- **Métricas** e **Revisão da semana** com tempo de foco, meta diária, rotinas e um card que comenta o que mudou (regras no aparelho, sem IA);
- **Widgets na tela inicial** (Hoje, Mês e Mês + Hoje), **Compartilhar de outros apps** (texto/links viram tarefa), busca nas tarefas, tema claro/escuro/**Lights out** com cor de destaque, barra inferior configurável e idiomas **Português, English e Español**.

A tarefa é o centro: cada uma vira um hub com as subtarefas, os lembretes e o tempo de foco dela. Tudo funciona sem
internet e fica no aparelho. Para usar em mais de um aparelho, o app sincroniza pelo Google Drive da própria
pessoa (pasta privada do app, sem servidor próprio); também há backup manual em JSON.

<p>
  <img src="docs/screenshots/tarefas.png" width="200" alt="Tarefas">
  <img src="docs/screenshots/agenda.png" width="200" alt="Agenda">
  <img src="docs/screenshots/metricas.png" width="200" alt="Métricas">
</p>

## Instalar

Baixe o `cadence-X.Y.Z.apk` da [última release](https://github.com/edenilsonmota/my-cadence/releases/latest)
e abra no celular (o Android pede para permitir a instalação dessa fonte). As versões novas instalam por cima,
sem perder dados, e o próprio app avisa quando sai uma (Ajustes → Atualizações).

Em celulares Samsung, tire o Cadence das "apps em suspensão" (Bateria → Limites de uso em segundo plano) para
os alarmes não atrasarem.

[Política de privacidade](docs/PRIVACIDADE.md)

### No computador (Linux e Windows, em teste)

A mesma base do celular, com menu lateral, atalhos de teclado e um ícone na barra do sistema com o Pomodoro e as
tarefas do dia. Funciona sem login; com a mesma conta do Google, recebe as tarefas do celular.

Baixe em [Releases](https://github.com/edenilsonmota/my-cadence/releases): `.deb` (Debian, Ubuntu), `.pkg.tar.zst`
(Arch, Omarchy) ou `-windows-setup.exe`. Como instalar cada um: `docs/RELEASE.md`.

Para compilar no próprio Linux:

```bash
tool/install_linux.sh            # compila e instala só para o seu usuário
tool/install_linux.sh --remover  # tira o programa (os dados ficam)
```

Precisa do Flutter, do GTK 3 e da biblioteca do ícone da barra (`libayatana-appindicator`; no Ubuntu,
`libayatana-appindicator3-dev`). Para o login com Google, veja `docs/google-cloud.md`.

## Desenvolvimento

Flutter 3.47+ (Dart 3.13) e Android SDK com a plataforma 37.

```bash
git clone https://github.com/edenilsonmota/my-cadence.git
cd my-cadence
flutter pub get
flutter run
flutter analyze && flutter test
```

O login com Google precisa dos IDs do cliente OAuth ([docs/google-cloud.md](docs/google-cloud.md)); sem eles o
app funciona normalmente, só sem sincronização. Versões e APK assinado: [docs/RELEASE.md](docs/RELEASE.md).

**Stack:** Flutter (Material 3 com sistema de design próprio, tema claro, escuro e Lights out), Riverpod, go_router,
drift (SQLite), `flutter_local_notifications`, `google_sign_in` + Drive API, ícones Lucide e
fonte Inter (OFL).

Mais detalhes: [plano do projeto](docs/PLANO.md), [sincronização](docs/SINCRONIZACAO.md) e
[sistema visual](docs/EVOLUCAO-VISUAL.md).

## Licença

[MIT](LICENSE)
