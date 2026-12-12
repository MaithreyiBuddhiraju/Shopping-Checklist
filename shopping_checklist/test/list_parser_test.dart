import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_checklist/import/list_parser.dart';

const sample = '''
[ ] ##### Trader Joes
[ ] Trash bags small & large
[ ] Trader Joe's hot chocolate mix?
[ ] Trader Joe's egg whites
[ ] Instant coffee
[ ] ##### WEGMANS
[ ] Cadbury hot chocolate mix
[ ] Salt (next time)
[ ] Carrots, Gobi
[ ] Fruits?
[ ] ##### WALMART
[ ] Dishwashing detergent
[ ] Kitchen tissues
[ ] ****INDIAN STORE****
[ ] Anapakaya
[ ] Idly dosa batter
[ ] ##### FOR PUJA
[ ] Flowers
[x] Coconut for puja
''';

void main() {
  test('splits stores on ##### and **** headers', () {
    final r = parseList(sample);
    expect(r.stores.map((s) => s.name),
        ['Trader Joes', 'Wegmans', 'Walmart', 'Indian Store', 'For Puja']);
    expect(r.stores.map((s) => s.items.length), [4, 4, 2, 2, 2]);
    expect(r.itemCount, 14);
  });

  test('keeps item text verbatim, including ? and (next time)', () {
    final w = parseList(sample).stores[1];
    expect(w.items.map((i) => i.name),
        ['Cadbury hot chocolate mix', 'Salt (next time)', 'Carrots, Gobi', 'Fruits?']);
  });

  test('checked boxes import as checked', () {
    final puja = parseList(sample).stores.last;
    expect(puja.items.map((i) => i.checked), [false, true]);
  });

  test('works without checkboxes; items before a header go to Imported', () {
    final r = parseList('Milk\n\n##### Costco\nEggs\n');
    expect(r.stores.map((s) => s.name), ['Imported', 'Costco']);
    expect(r.itemCount, 2);
  });

  test('repeated store headers merge', () {
    final r = parseList('##### A\nx\n##### a\ny\n');
    expect(r.stores.length, 1);
    expect(r.stores.single.items.length, 2);
  });

  test('normalizeKey matches case/apostrophe variants', () {
    expect(normalizeKey('Trader Joes'), normalizeKey("TRADER JOE'S"));
    expect(normalizeKey('Indian store'), normalizeKey('INDIAN STORE'));
  });

  test('real ColorNote list: 5 stores, 60 items', () {
    const real = '''
[ ] ##### Trader Joes
[ ] Trash bags small & large
[ ] Trader Joe's hot chocolate mix?
[ ] Trader Joe's egg whites
[ ] Instant coffee
[ ] ##### WEGMANS
[ ] Cadbury hot chocolate mix
[ ] Sour dough bread
[ ] Meds
[ ] Salt (next time)
[ ] Sugar (next time)
[ ] Milk 2% (next time)
[ ] Reg milk for curd (next time)
[ ] Cottage cheese
[ ] Gopi Paneer
[ ] Greek Yogurt
[ ] Heavy cream
[ ] Eggs
[ ] Passata or something
[ ] Pesto (next time)
[ ] Nature's path org instant oats
[ ] Maple syrup
[ ] Almond butter
[ ] Pasta
[ ] Spinach or arugula
[ ] Potatoes
[ ] Tomatoes
[ ] Onions
[ ] Lemon
[ ] Carrots, Gobi
[ ] Garlic
[ ] Ginger
[ ] Green peppers
[ ] Any veggies
[ ] Zucchini
[ ] Cilantro
[ ] Bananas
[ ] Fruits?
[ ] Always pads long
[ ] ##### WALMART
[ ] Dishwashing detergent
[ ] Kitchen tissues
[ ] ****INDIAN STORE****
[ ] Anapakaya
[ ] Idly dosa batter
[ ] Curry leaves
[ ] Green chillies
[ ] Veggies, any other
[ ] Roasted sooji
[ ] Green moong dal
[ ] Papad
[ ] Rotis
[ ] Deepam oil
[ ] ##### FOR PUJA
[ ] Flowers
[ ] Coconut for puja
[ ] Betel leaves
[ ] Mango leaves
[ ] New Akshintalu
[ ] Chandhanam paste
[ ] Turmeric powder
[ ] Yagnopaveetham
[ ] Vasthram
[ ] Vada pappu, Panakam
[ ] Panchaamrutham
''';
    final r = parseList(real);
    expect(r.stores.map((s) => s.items.length), [4, 33, 2, 10, 11]);
    expect(r.itemCount, 60);
  });
}
