/// Parses pasted plain-text lists (ColorNote style) into stores and items.
///
/// Recognised lines (after stripping an optional `[ ]` / `[x]` checkbox):
///   `##### Name`        store header (3+ #)
///   `****NAME****`      store header (2+ *)
///   anything else       an item under the current store
/// Blank lines are ignored.
library;

class ParsedItem {
  final String name;
  final bool checked;
  const ParsedItem(this.name, {this.checked = false});
}

class ParsedStore {
  final String name;
  final List<ParsedItem> items = [];
  ParsedStore(this.name);
}

class ParsedList {
  final List<ParsedStore> stores;
  const ParsedList(this.stores);
  int get itemCount => stores.fold(0, (s, st) => s + st.items.length);
}

/// Case-, punctuation- and spacing-insensitive key, so "Trader Joes",
/// "TRADER JOE'S" and "Trader Joe's" all match.
String normalizeKey(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// "FOR PUJA" -> "For Puja"; mixed-case names are left alone.
String displayStoreName(String raw) {
  final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  final hasLetters = RegExp(r'\p{L}', unicode: true).hasMatch(name);
  if (!hasLetters || name != name.toUpperCase()) return name;
  return name
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0] + w.substring(1).toLowerCase())
      .join(' ');
}

/// Items that appear before any store header go here.
const unsortedStoreName = 'Imported';

final _checkbox = RegExp(r'^\s*\[\s*([xX√✓✔]?)\s*\]\s*(.*)$');
final _hashHeader = RegExp(r'^#{3,}\s*(.*?)\s*#*\s*$');
final _starHeader = RegExp(r'^\*{2,}\s*(.*?)\s*\*{2,}\s*$');

ParsedList parseList(String text) {
  final stores = <String, ParsedStore>{}; // keyed by normalizeKey, ordered
  ParsedStore? current;

  ParsedStore storeFor(String rawName) {
    final key = normalizeKey(rawName);
    return stores.putIfAbsent(key, () => ParsedStore(displayStoreName(rawName)));
  }

  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    var line = rawLine.trim();
    var checked = false;
    final box = _checkbox.firstMatch(line);
    if (box != null) {
      checked = box.group(1)!.isNotEmpty;
      line = box.group(2)!.trim();
    }
    if (line.isEmpty) continue;

    final header = _hashHeader.firstMatch(line) ?? _starHeader.firstMatch(line);
    if (header != null) {
      final name = header.group(1)!.trim();
      if (normalizeKey(name).isNotEmpty) current = storeFor(name);
      continue;
    }

    current ??= storeFor(unsortedStoreName);
    current.items.add(ParsedItem(line.replaceAll(RegExp(r'\s+'), ' '),
        checked: checked));
  }

  return ParsedList(stores.values.toList());
}
