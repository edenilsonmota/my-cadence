import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/empty_state.dart';
import '../tasks/task_providers.dart';
import 'search_logic.dart';

/// Busca nas tarefas (título e notas).
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
    final hits = searchTasks(_query.text, tasks);

    final query = _query.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              tooltip: l10n.searchClear,
              icon: const Icon(AppIcons.close),
              onPressed: _query.clear,
            ),
        ],
      ),
      body: query.length < 2
          ? EmptyState(icon: AppIcons.search, message: l10n.searchIntro)
          : hits.isEmpty
          ? EmptyState(icon: AppIcons.search, message: l10n.searchNoResults)
          : ListView(
              padding: EdgeInsets.only(bottom: context.space.xxl),
              children: [
                for (final hit in hits)
                  ListTile(
                    leading: const Icon(AppIcons.tasks),
                    title: Text(
                      hit.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: hit.snippet == null
                        ? null
                        : Text(
                            hit.snippet!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                    onTap: () => context.push(Routes.task(hit.id)),
                  ),
              ],
            ),
    );
  }
}
