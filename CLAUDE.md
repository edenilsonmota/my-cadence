# My Cadence

App Flutter pessoal, offline-first: gerenciador de tarefas com rotinas, pomodoro, agenda e métricas.
Books e flashcards existiram até o esquema v11 e **foram removidos de propósito** (v12): não trazer de volta.
A especificação completa e as etapas estão em [docs/PLANO.md](docs/PLANO.md). Leia antes de começar uma etapa.

## Como trabalhar

- **Uma etapa por vez, na ordem do plano.** Ao terminar: `dart run build_runner build` (se mexeu em tabelas
  ou providers gerados; a flag `-d` não existe mais no build_runner 2.17), `flutter analyze` e `flutter test`
  limpos, commit com mensagem descritiva e **parar para revisão**.
- Os arquivos gerados (`*.g.dart` e `lib/l10n/generated/*.dart`) são versionados, para o projeto rodar logo após o clone.
- **Cada pacote entra só na etapa que o usa.** Antes de adicionar, conferir no pub.dev a versão estável e a
  compatibilidade com o Flutter instalado. Não inventar APIs: ler a documentação ou o código em `~/.pub-cache`.
- Declarar a versão mínima esperada de cada pacote (`^x.y.z`) para o resolvedor falhar alto, em vez de cair
  silenciosamente numa versão antiga.
- Na dúvida entre simples e "arquiteturalmente bonito", escolher o simples.
- Se uma decisão do plano se mostrar ruim na prática, parar e explicar antes de mudar.
- O que só dá para validar no celular (alarmes, notificações, reboot, gestos reais): testar no aparelho
  quando estiver conectado e registrar o resultado na mensagem do commit (não há checklist versionado).
- Repositório público: nunca commitar chaves, keystores, `.env`, `google-services.json` ou dados pessoais.

## Identidade

- Pacote Dart `my_cadence`; ID do app `com.nextinfor.mycadence` (Android e iOS, sem `_` porque o iOS não aceita).
- Nome no ícone: **Cadence**. Título interno e README: **My Cadence**.

## Arquitetura

- **Celular, computador e comum separados.** `lib/mobile/` e `lib/desktop/` guardam só o que é de cada um; todo o
  resto é comum e **não importa nenhuma das duas** (só `lib/main.dart` importa ambas; garantido por
  `test/app/platform_boundaries_test.dart`). O comum pergunta por recurso (`PlatformFeature`), nunca "é celular?".
  O que muda de forma fica em `AppPlatform` (`lib/app/platform/`): moldura, largura das telas, rotas e ajustes próprios.
- **Função nova é pensada para os dois**: regra e tela comuns, e em cada pasta só a parte que o aparelho exige.
- Fluxo de dados: **UI → provider (Riverpod) → repository → DAO (drift)**. Widgets só leem providers; a UI
  nunca fala com o DAO.
- Pastas (feature-first): `app/` (MaterialApp, tema, rotas, shell), `core/` (utilitários puros),
  `data/db` + `data/repositories`, `features/<domínio>/`, `shared/widgets/`. `test/` espelha `lib/`.
- Lógica pura (recorrência, ocorrências, layout do calendário, métricas) fica **sem Flutter** e tem
  teste unitário.
- Rotas centralizadas em `lib/app/router.dart` (`Routes`). Barra de navegação ajustável (`lib/app/nav_tabs.dart`,
  puro e testado; salvo em `device.navTabs`, não sincroniza): de 3 a 4 abas (padrão, e hoje todas: Tarefas, Agenda, Pomodoro e Métricas; o meio é do "+"); o restante e Ajustes ficam no menu lateral (`AppDrawer`) e abrem por cima do
  shell. `AppShell.isTab(context)` distingue tela em aba de tela empilhada; `openNavTab` troca para a aba ou empilha
  conforme a barra atual. `main.dart` e `pumpApp` carregam `device.navTabs` antes de criar o roteador
  (`initialNavTabsProvider`) para abrir na primeira aba sem piscar. **A aba Hoje foi integrada a Tarefas** (2.2.0): `today`
  numa barra salva vira `tasks` no mesmo lugar (`normalizeNavTabs`).

## Banco e sync

- Status `pausada` (v8): `TaskStatus.isActive` o exclui de Hoje, atrasados, lembretes e widgets; aparece em
  Tarefas com selo. Reagendar: `rescheduleToDay` (puro, `reschedule.dart`) + `showRescheduleSheet` (retoma a
  pausada). Tempo estimado em `estimatedMinutes` (o `estimatedPomodoros` é legado).
- Busca nas tarefas (`features/search/`, `searchTasks` puro; botão em todo `TabScaffold` de aba), revisão da semana
  (`features/week/`, `buildWeekReview` puro; menu lateral), `#tag` na adição rápida (`quick_tags.dart`) e
  modelos (`TaskTemplates`, `task_template.dart` puro, `templates.dart`; criar usa `ProviderScope.containerOf`).
- Layouts de widget (RemoteViews) só aceitam FrameLayout, LinearLayout, RelativeLayout, GridLayout, TextView,
  ImageView, Button, ImageButton, ProgressBar, ListView/GridView/StackView etc.; **`<View>` puro quebra o widget**
  ("Não foi possível adicionar widget"). Testar widgets no aparelho.
- Debug convive com a Release: `com.nextinfor.mycadence.debug`, nome "Cadence Dev" (`applicationIdSuffix`).
- Widget "Mês": o snapshot leva `months` (−2..+3) e o deslocamento fica por widget em `SharedPreferences`.
  O ✓ do widget "Hoje" abre `cadence://complete/<id>`.
- Toda tabela usa o mixin `SyncColumns` (id UUID v7, `createdAt`, `updatedAt`, `deletedAt`, `dirty`, `serverVersion`).
- Toda escrita nos DAOs passa por `SyncWrites` (`lib/data/db/sync_writes.dart`: `insertSynced`, `updateSynced`,
  `softDeleteSynced`), que aplica `updatedAt = now` e `dirty = true`. Nunca usar `into().insert`, `update()` ou
  `delete()` direto.
- **Nunca exclusão física**: sempre `deletedAt`. Cascatas: tarefa → subtarefas, tag → vínculos.
  Excluir tarefa é direto, com desfazer.
- **O que o app grava sozinho** (virada de rotina, fim do Pomodoro) usa `insertAutomatic`/`updateAutomatic`, nunca
  `updateSynced`: com `updatedAt = agora` venceria na mesclagem uma edição da pessoa ainda não recebida. Linha
  deduzida pelos dois aparelhos usa `stableId`.
- Toda leitura filtra `deletedAt.isNull()`.
- Tabelas de vínculo (`TaskTags`) e `AppSettings` têm chave única: re-vincular **revive** a
  linha excluída em vez de inserir outra.
- Repositórios criam com parâmetros nomeados (a UI não monta Companions) e `saveX(objeto)` grava só os campos
  editáveis, nunca as colunas de sync.
- DateTime fica no formato padrão do drift (inteiro, **segundos** desde a época, comparável sem depender de fuso).
  Não há milissegundos no banco.
- Enums como **`textEnum`** (o nome do valor). Renomear um valor exige migração.
- `PRAGMA foreign_keys = ON` no `beforeOpen`.
- **Migrações:** ao mudar o esquema, incrementar `schemaVersion`, rodar `dart run drift_dev make-migrations`
  (gera o dump em `drift_schemas/` e os helpers de teste), escrever o passo em `onUpgrade` e um teste de
  integridade de dados em `test/data/db/migrations/`. O teste de migração percorre todas as versões salvas.
- Testes de dados usam `openTestDb()` (`test/data/test_db.dart`, banco em memória).
- Sync (Etapa 11, `docs/SINCRONIZACAO.md`): Google Drive (`appDataFolder`) + JSON manual, sem backend.
  Snapshot em `features/sync/domain/snapshot.dart` (snake_case, datas ISO UTC, sem `dirty`/`serverVersion`, sem
  ajustes do aparelho: prefixos `sync.`, `device.`, `calendar.`). Mesclagem pura em `merge.dart` (vence o
  `updated_at` mais recente; empate pelo JSON canônico; vínculos e ajustes pela chave natural; tombstones de
  180 dias). `SnapshotRepository` lê o banco pelos metadados das tabelas e aplica em transação com
  `defer_foreign_keys`; `markClean` só limpa `dirty` se o `updated_at` ainda é o enviado.
- Cópia local automática diária (`autoBackupIfDue`, 7 últimas em `backups/auto`) e as de antes de substituir
  (5 últimas); "Restaurar cópia" na folha da conta usa a mesma prévia da importação.
- Ao mudar o esquema, acrescentar o upgrader do snapshot em `sync/domain/upgraders.dart` (e o teste).
- Orquestração: `SyncEngine` (um ciclo: versão → fetch → merge/apply → push condicional, até 3 tentativas;
  `markClean` do que foi enviado) e `SyncService` (Riverpod: ao abrir, ao voltar após 2 min, 30 s após
  alteração **pendente**, ao sair, botão; lock; backoff; offline silencioso; log em `sync.log`).
  `DriveTransport` usa `appDataFolder`, `version` do arquivo e cópia `.prev`; pede um cliente novo a cada
  operação (token do Google vale 1 h), limita cada requisição a 30 s e, em 401, descarta o token e tenta
  uma vez. Não há "restaurar sessão" ao abrir: a autorização do Drive vai pelo e-mail guardado. Conta: `GoogleAccountApi`
  (`google_sign_in` 7), configurada por `--dart-define-from-file=config/google.json` (`docs/google-cloud.md`).
- Testes de sync: `FakeSyncTransport`/`FakeAccountApi` (`test/helpers/fake_sync.dart`); `pumpApp` aceita
  `accountApi:` e `syncTransport:` (não sobrescrever esses providers por `overrides:`).
- Callbacks de UI que trocam de conta: depois de `await`, usar `ProviderScope.containerOf(context)`, não o
  `ref` do widget (o trecho da tela que chamou pode ter sumido).
- **Ler repositórios ANTES de abrir diálogo/folha** (`final repo = ref.read(...)` e depois `await show...`):
  com o teclado aberto, o trecho que chamou sai da tela, a lista o descarta e o `ref` deixa de valer. Os testes
  de widget não têm teclado e não pegam isso (foi o bug das tags no formulário, 1.5.1).

## Cores e ícones (dados)

- `Tags.colorKey`, `Tasks.colorKey`/`iconKey`: **chaves** (paleta `PaletteKey`,
  catálogo `IconCatalog`), nunca ARGB nem codePoint. Chave desconhecida cai na herança.
- Herança em `features/tasks/task_appearance.dart` (puro, testado): cor da tarefa → mãe → 1ª tag (alfabética)
  → padrão; ícone da tarefa → mãe → padrão. O padrão vem da repetição (`defaultColorKeyFor`/`defaultIconKeyFor`
  em `data/db/legacy_kind.dart`: repete = verde/`repeat`, senão azul/`square-check`). Na UI,
  `appearanceResolverProvider`; ícone padrão `AppIcons.taskDefault(repeats:)`.
- **Sem tipo de tarefa desde o esquema v8**: a coluna `kind` fica (legado, tarefas novas `simples`), mas nada na
  interface lê o tipo; a separação é por tags. A migração grava cor/ícone onde a aparência mudaria
  (`legacyKindFixes`, também no upgrader do snapshot). Nos detalhes, o Pomodoro (`HubFocus`)
  só vira seção com foco ou estimativa.
- Seletor único `showAppearancePicker` (`shared/widgets/appearance_picker.dart`); `AppearanceBadge` e `TagChip`.

## Computador (`lib/desktop/`)

- `runDesktop`: banco em `~/.local/share/com.nextinfor.mycadence` (Debug: `.debug`), `DesktopWindow` (fechar esconde, se
  houver ícone na barra), `TrayController` e `BrowserAccountApi`. O fluxo de login e os limites: `docs/SINCRONIZACAO.md`.
- Ícone da barra: o conteúdo é `tray_model.dart` (puro, testado); o desenho é um arquivo novo a cada mudança, porque a
  barra guarda a imagem pelo nome. O menu só é refeito quando muda (refazer fecha o que está aberto).
- O Linux não agenda notificações: `DesktopScheduler` espera a hora com o app aberto e confere pelo relógio a cada 15 s.
- `window_manager` 0.5 e `tray_manager` 0.5 de propósito: as versões seguintes trocaram a base nativa.
- Testes: `pumpApp(platform: const DesktopPlatform(), size: Size(1180, 780))`, como em `test/desktop/desktop_app_test.dart`.
- Instalar e testar: `tool/install_linux.sh`.

- Pacotes: `packaging/` + `.github/workflows/release.yml` (`.deb`, pacman e Windows, instalados e abertos no CI).
  Não mudar o `AppId` do instalador, nem `CompanyName`/`ProductName` do `Runner.rc` (é a pasta de dados no Windows).
- No Windows, o aviso devolve um texto só: os botões levam "ação|tarefa" (`readNotificationTap`).

## Regras de domínio que não podem escorregar

- **Pomodoro sem `Timer` acumulando**: decorrido = `(pausedAt ?? agora) - startedAt - pausedTotalMs`.
  Pausar cancela a notificação de fim; retomar soma a pausa e reagenda.
- **ID de notificação** = FNV-1a do UUID reduzido a 31 bits. **Nunca `String.hashCode`** (muda entre execuções).
- Recorrência em RRULE (subconjunto DAILY/WEEKLY/MONTHLY, INTERVAL, BYDAY, BYMONTHDAY com um dia, UNTIL; dia 31 em mês
  curto = último dia; arrastar na agenda muda o dia do mês, `moveSeries`, adiar não); rotina é uma linha só; ocorrências
  futuras no calendário são virtuais.

## Rotinas e alarmes

- Concluir sempre por `TasksRepository.completeTask` (nunca `setStatus(feita)` direto): rotina grava o
  histórico, avança prazo/início (`core/routine.dart`), reabre subtarefas e, depois do UNTIL, fica feita.
- Lembretes são **derivados das tarefas**: `AlarmSync` (`features/tasks/alarms.dart`) observa todas as
  tarefas e agenda/cancela o que mudou; na abertura reagenda tudo. Não agendar notificação de tarefa
  em outro lugar.
- Criar e editar é uma folha só (`task_sheet.dart`, `TaskSheetPage` nas rotas `newTask`/`editTask`): título, notas e a
  **lista** dos seis campos (`TaskField`, rótulo e valor), igual nos dois casos. A grade de quadradinhos e o Enter que
  criava em sequência saíram na 2.4.0 a pedido: não trazer de volta. Cada campo abre um painel só dele, com
  controles de altura fixa (`shared/widgets/form_controls.dart`), uma frase embaixo dizendo o que vai acontecer
  (`task_draft_text.dart`) e "Pronto", que volta para a lista. **Nada de chips que quebram linha com larguras
  diferentes** (era confuso).
- Lembrar: primeiro como avisar (Não, Notificação, Alarme), depois quando. **Tarefa com hora já nasce com notificação na
  hora** (`TaskDraft.suggestReminder`), até a pessoa escolher outra coisa; dia inteiro nasce sem aviso.
- Regras do rascunho em `task_draft.dart` (puro): `setDay`, `setBegin`, `setEnd`, `setRepeat`, `toggleWeekday`.
  Início e fim ficam no mesmo dia; tarefa antiga com dias diferentes (`spansDays`) é preservada. Antecedências:
  `timedReminderChoices` (na hora, 15 min, 1 h, 1 dia) e `allDayReminderChoices`; as já escolhidas fora da lista
  continuam aparecendo. `TaskDraft.setAllDay` descarta as que não valem no modo novo.
- A antecedência do lembrete conta do **início** quando ele tem hora (bloco da agenda avisa ao começar);
  senão, do prazo. Tarefa de dia inteiro lembra na hora do ajuste `tasks.allDayReminderHour`
  (padrão 9h; `AlarmSync.setAllDayHour`; o isolate das ações lê o mesmo ajuste) menos a antecedência.
- Cada tarefa tem `reminderMode` (`notificacao` ou `alarme`, esquema v4), múltiplos lembretes (`reminderOffsets`,
  ex.: `'0,15,1440'`, esquema v5; `reminderMinutesBefore` guarda a menor antecedência por compatibilidade) e
  opcionalmente "Insistir se atrasar" (`nagIntervalMinutes`, até `maxNagRepeats = 5` repetições após o horário).
  IDs estáveis via FNV-1a (`core/notification_id.dart`: `taskReminderNotificationId`, `taskNagNotificationId`).
- Modo `alarme` (`AlarmKind.taskAlarm`) no Android é um despertador próprio, `packages/cadence_alarm` (plugin interno, para
  valer também no isolate das ações): `setAlarmClock` → `RingService` (som de alarme em repetição, volume a 85% e
  devolvido no fim, vibração, até 10 min) → `RingActivity` por cima do bloqueio: o círculo
  (`SnoozeDial`) é o botão da soneca, 5 min e − / + de 5 em 5 até 60 (cada alarme volta a 5), Parar e Concluir. A cor de
  destaque vai do Dart (`CadenceAlarm.setAccent`, em `mobile_main.dart`); a fonte sai dos assets do app (`RingLook`).
  A soneca é nativa; "Concluir" usa o `ActionBroadcastReceiver` do flutter_local_notifications **pelo nome**: conferir ao
  atualizar esse pacote. Os alarmes ficam em `SharedPreferences` e são refeitos no reinício e na atualização do app.
  `AlarmSync` não cancela o que já tocou enquanto a tarefa espera resposta (calaria o alarme ou a soneca).
- Diagnóstico em Ajustes → Diagnóstico de alarmes (`Routes.alarmDiagnostics`, `alarm_diagnostics.dart`): consulta
  via `MainActivity` (`com.nextinfor.mycadence/alarm_permissions`) notificações, canais, alarmes exatos, tela cheia
  (Android 14+) e otimização de bateria, abrindo cada tela do sistema; o formulário avisa quando há bloqueio.
- Ação da notificação comum: "Concluir" (no iOS e no computador há também as de adiar), rodando em isolate de segundo plano (`notification_actions.dart`, `@pragma('vm:entry-point')`).
  No hub da tarefa, botão "Adiar" oferece 10 min, 1 h e "Amanhã cedo" (na hora de dia inteiro). O banco usa
  `shareAcrossIsolates`, WAL e `busy_timeout`; ao voltar ao app, as consultas são forçadas a reler.
- Aviso diário opcional (`daily_reminders.dart` + `dailyReminderSyncProvider`, prefixo `reminders.`): resumo
  diário de tarefas (abre Tarefas), canal `resumos_diarios`, reagendado ao mudar os dados.
- Nos testes, `alarmSchedulerProvider` é trocado por `FakeScheduler` (`test/helpers/fake_scheduler.dart`).
- Testar alarme no aparelho: fechar com `adb shell am kill` (o `force-stop` apaga os alarmes do app).

## Pomodoro

- Fonte da verdade é a linha em `PomodoroSessions`; tempo sempre por `pomodoro_logic.dart`
  (`elapsed`, `remaining`, `endTime`), nunca acumulado em Timer.
- `PomodoroController` (Riverpod) inicia/pausa/retoma/para, agenda o aviso de fim (id fixo
  `pomodoroNotificationId`, payload `pomodoro`) e fecha a sessão vencida em `checkDue()`, chamado pelo
  timer do fim, pela batida de 1 s da tela e ao voltar o app. Sessão vencida fecha com
  `endedAt = endTime`, não com a hora em que o app percebeu.
- Tempo registrado à mão (esquema v7, `PomodoroSessions.manual`): `PomodoroRepository.logManualFocus` grava uma
  sessão de foco já encerrada (`completed` e `manual`). Conta no foco e nas métricas, **não** como pomodoro
  concluído (estimado × realizado, `summarizeFocus`) nem no ciclo de pausas. Folha `showManualTimeSheet`
  (`features/pomodoro/manual_time_sheet.dart`), aberta pelo hub ("Registrar tempo") e por cada dia do
  histórico da rotina, já no dia e na hora da ocorrência; ela lista e apaga o que já foi registrado à mão naquele dia.
- Ajustes do pomodoro ficam em `AppSettings` com prefixo `pomodoro.` (`PomodoroSettings`).
- Riverpod 3: provider só lido com `ref.read(x.future)`, sem ninguém escutando, fica pausado e não
  completa. Quem precisa ler assim deve manter um `ref.listen` no provider.
- Nos testes, `tickerProvider` é um stream parado e `screenAwakeProvider` é falso (ver `pumpApp`);
  para simular o fim, avance o relógio do teste e `tester.pump(duração)`.

## Agenda (calendário)

- **Dia | Semana | Mês** num `SegmentRow` no topo (2.6.0). Semana é sempre de 7 dias, de segunda a domingo. **Nada fica escondido**:
  o Dia lista tudo o que não tem horário (`UntimedList`) acima das horas; Semana e Mês trazem a lista completa do dia escolhido
  (`DayPane`, em `day_list.dart`), embaixo ou, a partir de 700 dp, ao lado. Todo "+N" precisa dessa lista por perto.
- Bloco com menos de `narrowBlock` (56 dp, a semana no celular) mostra só cor e hora. No mês do celular, bolinhas. Nos lugares
  contados, o que é só daquele dia vem antes das rotinas. Só a ocorrência atual da rotina tem o botão de concluir.
- Linha do tempo própria (`Stack` + `Positioned`), sem pacote de calendário: `calendar_view` não arrasta
  blocos e `kalender` (0.x) traz controlador e layout próprios.
- Dados: `watchTasksInRange(from, to)` (o que toca o intervalo + **todas** as rotinas, senão a feita hoje some do dia)
  e `expandOccurrences` (`features/calendar/calendar_entries.dart`, puro): o prazo atual da rotina é a
  ocorrência real, as seguintes são virtuais e o histórico (`TaskCompletions`) vira ocorrências feitas.
- Bloco de tarefa com hora: `startAt..dueAt`; só um dos dois (ou iguais) = 30 min. Sobreposição em colunas por `layoutOverlaps` (`core/calendar_layout.dart`).
- Arrastar (toque longo) chama `moveEntry`/`resizeEntry` e grava por `TasksRepository.rescheduleTask`
  (só início, prazo e `hasTime`). Rotina: mover qualquer ocorrência move a série. Os 16 dp de baixo do
  bloco redimensionam. Toque longo no vazio abre `Routes.newTask(at:)` arredondado em 15 min.
- Ajustes com prefixo `calendar.` (`CalendarSettings`: modo e camada de pomodoros). Zoom (pinça) fica só
  em memória (`hourHeightProvider`).

## Google Agenda (`features/google_calendar/`)

- **Só leitura, desligado por padrão** (Ajustes → Sincronizar Google Agenda; `calendar.google.*`, por aparelho). Nunca escrever
  no Google nem enviar tarefas para lá: foi pedido assim. O escopo é `calendar.readonly`, pedido só ao ligar
  (`GoogleAccountApi.authorizeCalendar`); no computador é um novo consentimento que troca o acesso guardado.
- Eventos ficam num arquivo do aparelho (`google_calendar.json`), fora do banco, das cópias e da sincronização. São buscados
  por ano, conforme a pessoa navega (`ensure`); sem internet vale o que já veio.
- Na agenda, tarefa é bloco cheio; evento é claro com barra ao lado (`GoogleEventBlock`, `GoogleEventChip`) e não arrasta. A cor
  é a da paleta mais próxima (`PaletteKey.nearest`).
- Importar (`google_import.dart`, puro) abre a tarefa nova preenchida. Regra que o app não repete igual = só aquela data, com
  aviso. O vínculo `google.import.<evento ou série>` sincroniza: esconde o evento e impede importar duas vezes; excluir a tarefa
  devolve o evento.
- `googleBusyProvider`: aviso de horário ocupado na folha da tarefa (não impede de criar).
- Testes: `FakeGoogleCalendarApi` (`pumpApp(calendarApi:, calendarCache:)`).

## Métricas

- Agregações puras em `features/stats/stats_logic.dart`, com testes. Um período (`StatsPeriod`: semana, mês, 6 meses)
  no topo vale para a tela inteira; a comparação é com o período anterior **até o mesmo ponto** (`previousRange`).
  Foco conta só sessões `foco`, pelo início, sem as pausas (`elapsed`). `routineRows` junta histórico e ocorrências
  em aberto (em aberto antes de hoje = perdida).
- Foco por tag: cada tag da tarefa recebe o tempo inteiro, e subtarefa herda as tags das tarefas acima
  (`tagsWithAncestors`).
- Card que conversa (`InsightCard`): **regras, sem IA e sem rede**. `insights.dart` (puro, testado) devolve as
  observações por importância e as divide em "falas" (`insightPages`: a 1ª abre com o resumo do período; a 3ª frase gira
  com o dia); os textos ficam em `insight_text.dart`. Diferença pequena ou base fraca
  não vira frase. São dois cards: o que andou e, em vermelho (`Insight.behind`), o que ficou para trás (`plannedRows`:
  total, por tag, tarefas que passaram do dia, rotinas que falham). Observação nova = classe `Insight` + regra + frase nos 3 idiomas + teste.
- Tela **compacta** e só de leitura: números no topo (`MetricTiles`), textos e gráficos menores que no resto do app.
  **Nada de botão de iniciar foco aqui** (é do Pomodoro). Tocar numa rotina abre o histórico dela.
- Gráfico próprio (`SimpleBarChart`, `shared/widgets/bar_chart.dart`), sem pacote. A meta diária é a linha tracejada
  da semana.

## UI e testes

- Telas leem providers (`features/<domínio>/*_providers.dart`); ações chamam o repositório via
  `ref.read(xRepositoryProvider)`. O "hoje" vem de `todayProvider` (vira sozinho à meia-noite), nunca
  de `DateTime.now()` espalhado.
- Lógica de tela que dá para testar sem Flutter fica em arquivo puro (ex.: `task_lists.dart`, `task_draft.dart`).
- `Routes.newTask` aceita um `TaskDraft` no `extra` da rota (texto compartilhado) para abrir já preenchida.
- Rotas de tarefa: `Routes.task(id)` (hub, alvo dos deep links), `Routes.editTask(id)`, `Routes.newTask(...)`.
  Abrem no navegador raiz, por cima das abas.
- Antes de abrir seletor de data/hora ou diálogo a partir de um formulário, tirar o foco do campo de
  texto (senão o foco volta ao campo ao fechar e o teclado sobe).
- Nas abas, criar é o "+" do meio da barra (`CadenceNavigationBar`); o FAB só existe com a tela aberta fora da barra,
  com `heroTag: null`. Topo das abas: `TabAppBar` (título grande, ações, conta e menu à direita).
- Tela empilhada simples: `ListPage` + `ListPageTitle` (`tab_scaffold.dart`) com `LinkRow`, `SwitchRow`,
  `StepperRow.number` e `SegmentRow` (`form_controls.dart`); nada de `ListTile`, `ChoiceChip` ou `SegmentedButton` nelas.
  Ajustes é um índice com o valor atual de cada item; cada assunto tem a própria tela (`features/settings/`).
- O menu lateral (`AppDrawer`) é do `AppShell`, não da aba, para cobrir a barra: abrir com `AppShell.openDrawer(context)`.
  No topo dele e de Ajustes fica o `AccountCard`, que abre a folha da conta.
- Tarefas: data no topo e, em Abertas, o progresso do dia (`DayProgress`) e as metas. Listas puras em `task_lists.dart`:
  Abertas (`groupByDue` + `withDueSubtasks`, que traz para o dia as subtarefas de hoje e atrasadas), Rotinas e Feitas.
  `TaskTile` tem uma linha de detalhes em texto e a data ou hora à direita (`underToday`: sem repetir "hoje").
- Filtros e opções curtas: `ToggleGrid` (colunas iguais), nunca `FilterChip`.
- Detalhes da tarefa (`task_page.dart`): tudo na margem da página, linhas `LinkRow` que abrem a edição já no campo
  (`Routes.editTask(id, field:)`), histórico em `OccurrenceStrip` e barra fixa embaixo (adiar, foco, concluir).
- Testes da folha da tarefa: `editTaskField(tester, 'Tags', ...)` (`pump_app.dart`). A fonte dos testes é larga: estouro
  de largura neles é o mesmo que letra grande no aparelho; corrigir o layout, não o teste.
- Testes de widget: `pumpApp(tester, seed: ..., today: ...)` de `test/helpers/pump_app.dart` (banco em
  memória, 360 dp, hoje fixo) e **`settle(tester)` no lugar de `pumpAndSettle`**, porque o banco só
  responde em tempo real. Ler o banco no teste com `tester.runAsync`.
  Depois de `enterText`, chamar `settle` antes de tocar em botões que dependem do texto (senão o botão
  ainda está desabilitado). Antes de tocar em algo que pode estar fora da tela, `tester.ensureVisible`.
- O relógio vem de `clockProvider` (`lib/app/clock.dart`); `pumpApp` fixa ao meio-dia do "hoje" do
  teste, ou usa o `clock:` passado. Para trocar outros providers no teste, `overrides:`.

## Estilo

- Internacionalização via `flutter gen-l10n` (`l10n.yaml`, `lib/l10n/app_{pt,en,es}.arb` → `lib/l10n/generated/`):
  suporte a **Português (Brasil)**, **English** e **Español**, com seleção em Ajustes → Idioma
  (`device.locale`, local do aparelho, pré-carregado em `main.dart` e `pumpApp`; padrão `pt_BR` nos testes).
  Telas usam `context.l10n` e `context.lang` (`lib/app/l10n/l10n.dart`); formatadores puros recebem `lang:`.
- Sistema de design em `lib/app/theme/` (ver `docs/EVOLUCAO-VISUAL.md`): tokens `context.space`,
  `context.radius`, `context.motion` (já respeita "remover animações"), `context.palette` (12 cores por chave,
  tons `tint`/`strong`/`onTint` gerados em HCT, contraste testado) e `context.type` (seção, métrica, timer).
  Fonte empacotada: Inter (OFL).
- Ícones só pelo `AppIcons` (`lib/app/theme/app_icons.dart`, Lucide traço 300; o 500 marca estado ativo).
  Mesma ação, mesmo ícone. Tamanhos em `AppIconSize` (16 meta, 20 padrão, 24 ação, 32 destaque).
- Temas dos componentes em `lib/app/theme/components.dart` (AppBar plana, campos preenchidos, botões, chips,
  diálogos, folhas com alça, SnackBar flutuante, transição fade + leve subida). Carregando = `SkeletonList`/
  `SkeletonPage`; `Pressable` (escala 0,98) e `StaggeredEntry` (cascata só na 1ª vez) em `shared/widgets/`.
  Catálogo em `/dev/componentes` (só debug, pelo menu). Componente que se repete vai para o catálogo.
- Nada de `Colors.*`, `Color(0x..)`, `Icons.*`, `fontSize:` ou duração literal fora do tema:
  `test/app/theme/visual_debt_test.dart` é uma catraca por arquivo (só pode baixar; arquivo novo começa em 0).
- Tema claro, escuro neutro (cinza puro, `#121212`, sem tom de cor nos fundos) e escuro "Lights out" (`#000000` e alto contraste) com cor de destaque
  escolhida pelo usuário (`AppAccentColor`: Azul, Amarelo, Rosa, Violeta, Laranja, Verde) em
  `lib/app/theme/app_theme.dart` e `palette.dart`; escolha em Ajustes → Tema e cor (`device.themeMode`,
  `device.accentColor`, `device.lightsOut`, locais do aparelho, pré-carregados em `main.dart` e `pumpApp`).
  Testar em 360 dp de largura.
- Lints estritos em `analysis_options.yaml` (inclui `prefer_const_constructors`, `always_declare_return_types`,
  `avoid_dynamic_calls`, `require_trailing_commas`). Rodar `dart format` antes do commit.

## Regra do design

- **Toda tela nova usa os tokens, o `AppIcons`, a paleta e o catálogo; componente que falta entra no catálogo,
  nunca dentro da tela.** A catraca (`visual_debt_test.dart`) está zerada: qualquer valor visual solto falha.
- Goldens dos componentes em `test/golden/` (fontes reais via `test/helpers/golden_fonts.dart`).
  Atualizar com `flutter test --update-goldens test/golden` e conferir a imagem antes do commit.

## Release e atualizações

- Ao fim de cada tarefa: subir a versão, escrever `docs/releases/vX.Y.Z.md` (notas que o CI põe na Release e o
  app mostra na atualização), commit, tag e push.
- APK assinado pela chave de release (`~/keys`, fora do git; `android/key.properties` ou variáveis
  `ANDROID_*` no CI; sem elas, cai na chave debug). Tag `vX.Y.Z` (igual à versão do `pubspec.yaml`) →
  GitHub Actions publica a Release com todos os instaladores (`docs/RELEASE.md`). O `+n` da versão sempre sobe.
- O app consulta a última Release (`features/update/`): ao abrir, no máximo 1×/dia (`device.updateLastCheck`),
  e em Ajustes → Atualizações. Nos testes, `pumpApp(releaseFetcher:, openedUrls:)`; versão fixa `1.0.0`.

## Ambiente

- Flutter 3.47 / Dart 3.13. `flutter_local_notifications` 23 exige `compileSdk = 37` e AGP ≥ 9.1.1.
- Plugins Android antigos compilam com `compileSdk 37` forçado em `android/build.gradle.kts`.
- No Linux não dá para compilar iOS: a configuração iOS é feita seguindo o README dos plugins, mas sem build.
