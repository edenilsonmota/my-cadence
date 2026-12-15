# My Cadence

App pessoal de organização para Android, offline-first, que junta num lugar só:

- **Tarefas** e subtarefas, com rotinas recorrentes (não acumulativas por padrão, com histórico completo pesquisável e editável), intervalo de horário (`início – fim`), modelos de tarefa, tags gerenciáveis, Lixeira para restaurar exclusões e lembretes com alarme;
- **Flashcards** com repetição espaçada (algoritmo FSRS, o mesmo do Anki moderno), modo **Prática livre / Invertido** (sem alterar o agendamento), leitura em voz alta (TTS normal e devagar), busca/filtro no deck e importação/exportação CSV;
- **Pomodoro** ligado às tarefas, com registro manual de tempo e metas diárias opcionais;
- **Books**: árvore unificada estilo Notion onde todo caderno e página tem ícone ou emoji próprio, conteúdo rico editável e subpáginas ilimitadas (com menu lateral e caminho `/`); escrita fluida, barra rolável acima do teclado, bloco de código com seletor de linguagem e cópia, desfazer/refazer, tabelas configuráveis e editáveis, imagens da câmera/galeria com recorte, zoom e sync no Google Drive, detecção automática de links colados (capa grande, capa pequena ou menção) e importação/exportação Markdown/Zip;
- **Agenda** com visões de dia, semana e mês, arrastando os blocos;
- **Métricas** e **Revisão da semana** com tempo de foco, revisões, metas diárias e mapa de rotinas;
- **Widgets na tela inicial** (Hoje, Mês e Mês + Hoje), **Compartilhar de outros apps** (texto/links viram tarefa, card ou nota), busca geral, tema claro/escuro/**Lights out** com cor de destaque, barra inferior configurável e idiomas **Português, English e Español**.

A tarefa é o centro: cada uma vira um hub com os cards, o tempo de foco e as páginas dela. Tudo funciona sem
internet e fica no aparelho. Para usar em mais de um aparelho, o app sincroniza pelo Google Drive da própria
pessoa (pasta privada do app, sem servidor próprio); também há backup manual em JSON.

<p>
  <img src="docs/screenshots/hoje.png" width="200" alt="Hoje">
  <img src="docs/screenshots/agenda.png" width="200" alt="Agenda">
  <img src="docs/screenshots/revisar.png" width="200" alt="Revisar">
  <img src="docs/screenshots/books.png" width="200" alt="Books">
</p>

## Instalar

Baixe o `cadence-X.Y.Z.apk` da [última release](https://github.com/edenilsonmota/my-cadence/releases/latest)
e abra no celular (o Android pede para permitir a instalação dessa fonte). As versões novas instalam por cima,
sem perder dados, e o próprio app avisa quando sai uma (Ajustes → Atualizações).

Em celulares Samsung, tire o Cadence das "apps em suspensão" (Bateria → Limites de uso em segundo plano) para
os alarmes não atrasarem.

[Política de privacidade](docs/PRIVACIDADE.md)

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
drift (SQLite), `fsrs`, `flutter_local_notifications`, `flutter_tts`, AppFlowy Editor
([fork](https://github.com/edenilsonmota/appflowy-editor/tree/cadence/file-picker-13)), `google_sign_in` +
Drive API, `fl_chart`, ícones Lucide e fontes Inter, Literata e JetBrains Mono (OFL).

Mais detalhes: [plano do projeto](docs/PLANO.md), [sincronização](docs/SINCRONIZACAO.md) e
[sistema visual](docs/EVOLUCAO-VISUAL.md).

## Licença

[MIT](LICENSE)
