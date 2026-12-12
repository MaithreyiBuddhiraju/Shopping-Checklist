import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../import/list_parser.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Paste a ColorNote-style list, review what will be imported, then import.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final _ctl = TextEditingController();
  ParsedList _parsed = const ParsedList([]);
  bool _importing = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _reparse() => setState(() => _parsed = parseList(_ctl.text));

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null) return;
    _ctl.text = data!.text!;
    _reparse();
  }

  /// Per parsed store: matching existing store (or null) and how many of its
  /// items are already there.
  ({bool exists, int fresh, int dupes}) _plan(AppState app, ParsedStore ps) {
    final match = app.stores
        .where((s) => normalizeKey(s.name) == normalizeKey(ps.name))
        .firstOrNull;
    final have = <String>{
      if (match != null)
        for (final c in match.categories)
          for (final i in c.items) normalizeKey(i.name)
    };
    var fresh = 0, dupes = 0;
    for (final it in ps.items) {
      if (have.add(normalizeKey(it.name))) {
        fresh++;
      } else {
        dupes++;
      }
    }
    return (exists: match != null, fresh: fresh, dupes: dupes);
  }

  Future<void> _import() async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _importing = true);
    final r = await app.importList(_parsed);
    messenger.showSnackBar(SnackBar(
      content: Text('Imported ${r.itemsAdded} item'
          '${r.itemsAdded == 1 ? '' : 's'}'
          '${r.storesCreated > 0 ? ', ${r.storesCreated} new store${r.storesCreated == 1 ? '' : 's'}' : ''}'
          '${r.itemsSkipped > 0 ? ' (${r.itemsSkipped} already there)' : ''}'),
    ));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final plans = [for (final s in _parsed.stores) (s, _plan(app, s))];
    final toAdd = plans.fold(0, (n, p) => n + p.$2.fresh);

    return Scaffold(
      appBar: AppBar(title: const Text('Import list')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text(
            'Paste your list. Lines like "##### Store" or "****STORE****" '
            'start a store; every other line is an item. "[ ]" / "[x]" '
            'checkboxes are understood.',
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctl,
            onChanged: (_) => _reparse(),
            minLines: 6,
            maxLines: 12,
            decoration: const InputDecoration(
              hintText: '##### Wegmans\nMilk\nEggs\n##### Walmart\n…',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.content_paste, size: 18),
              label: const Text('Paste from clipboard'),
            ),
          ),
          if (plans.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Preview', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            for (final (s, p) in plans)
              Card(
                child: ListTile(
                  dense: true,
                  leading: Icon(
                      p.exists ? Icons.storefront_outlined : Icons.add_business,
                      color: p.exists ? AppColors.navy : AppColors.orange),
                  title: Text(s.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text([
                    p.exists ? 'existing store' : 'new store',
                    '${p.fresh} to add',
                    if (p.dupes > 0) '${p.dupes} already there',
                  ].join(' · ')),
                ),
              ),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: toAdd == 0 || _importing ? null : _import,
            child: Text(toAdd == 0
                ? 'Nothing to import'
                : 'Import $toAdd item${toAdd == 1 ? '' : 's'}'),
          ),
        ],
      ),
    );
  }
}
