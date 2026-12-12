# CLAUDE.md

## Project
Personal shopping checklist: Flutter Android app in `shopping_checklist/`, forked from Packing-Checklist. Local-only (no network, accounts or sync). Stack: Flutter, sqflite, provider, Material 3.

## Commands
- Run: `cd shopping_checklist && flutter run`
- Analyze / test: `flutter analyze`, `flutter test`
- Debug APK: `flutter build apk --debug`

## Architecture (shopping_checklist/lib/)
- `models/` plain data classes; `db/` sqflite helper (all writes transactional where multi-row; `PRAGMA foreign_keys = ON` is required for cascade deletes — don't remove)
- `state/` one ChangeNotifier (AppState): every mutation writes to DB first, then updates memory, then notifies
- `screens/`, `widgets/` UI

## Rules
- App ID `com.maithreyi.shopping_checklist`; DB `shopping_checklist.db`. Never reuse the packing app's ID/DB.
- Hierarchy: Store → Category → Item. Item `checked` = got it.
- Menu: Save list (snapshot), Restore saved list, Reset (removes all items, keeps stores/categories).
- Import list (menu): paste text; `#####`/`****` lines = stores, others = items (ColorNote `[ ]` boxes OK); merges, skips duplicates, items go in per-store "Items" category. Parser: `lib/import/list_parser.dart`.
- Checked items sink to the bottom of their category (list is always [unchecked..., checked...]; see Category.insertIndexFor/clampIndexFor). Items move between categories via category long-press → Move items… (multi-select) or the Category dropdown in the item edit sheet.
- Roadmap (not built): Maybe/Next-trip marks, buy-again chips, home-screen widget, sharing with husband.
