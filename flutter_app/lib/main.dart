import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChiBepazamApp());
}

const orange = Color(0xFFE2532B);
const darkOrange = Color(0xFFC33D17);
const cream = Color(0xFFFBF3E7);
const ink = Color(0xFF2B1D15);
const muted = Color(0xFF8A7667);
const weekDays = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];

String fa(int number) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return number.toString().split('').map((c) {
    final value = int.tryParse(c);
    return value == null ? c : digits[value];
  }).join();
}

class Ingredient {
  const Ingredient(this.id, this.emoji, this.label, this.group);
  final String id, emoji, label, group;
}

class FoodGroup {
  const FoodGroup(this.id, this.title, this.emoji, this.items);
  final String id, title, emoji;
  final List<Ingredient> items;
}

class Recipe {
  const Recipe(this.id, this.name, this.emoji, this.minutes, this.category, this.need, this.optional, this.steps);
  final String id, name, emoji, category;
  final int minutes;
  final List<String> need, optional, steps;

  factory Recipe.fromRow(List<dynamic> row) => Recipe(
    row[0] as String,
    row[1] as String,
    row[2] as String,
    row[3] as int,
    row[4] as String,
    (row[5] as List<dynamic>).cast<String>(),
    (row[6] as List<dynamic>).cast<String>(),
    (row[7] as List<dynamic>).cast<String>(),
  );
}

class FoodData {
  FoodData(this.groups, this.recipes) {
    ingredients = {for (final group in groups) for (final item in group.items) item.id: item};
  }
  final List<FoodGroup> groups;
  final List<Recipe> recipes;
  late final Map<String, Ingredient> ingredients;

  factory FoodData.fromJson(Map<String, dynamic> json) {
    final groups = (json['groups'] as List<dynamic>).map((entry) {
      final raw = entry as Map<String, dynamic>;
      final id = raw['id'] as String;
      final items = (raw['items'] as List<dynamic>).map((row) {
        final item = row as List<dynamic>;
        return Ingredient(item[0] as String, item[1] as String, item[2] as String, id);
      }).toList();
      return FoodGroup(id, raw['title'] as String, raw['emoji'] as String, items);
    }).toList();
    final recipes = (json['recipes'] as List<dynamic>)
        .map((row) => Recipe.fromRow(row as List<dynamic>)).toList();
    return FoodData(groups, recipes);
  }
}

class ChiBepazamApp extends StatelessWidget {
  const ChiBepazamApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'چی بپزم؟',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: orange, primary: orange, surface: const Color(0xFFFFFDF9)),
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: ink, elevation: 0, surfaceTintColor: Colors.transparent),
      cardTheme: CardThemeData(
        color: const Color(0xFFFFFDF9),
        elevation: 1,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFEFE2D3))),
      ),
    ),
    home: const FoodLoader(),
  );
}

class FoodLoader extends StatelessWidget {
  const FoodLoader({super.key});

  Future<FoodData> load() async {
    final raw = await rootBundle.loadString('assets/food_data.json');
    return FoodData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FoodData>(
    future: load(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(body: Center(child: Text('بارگذاری اطلاعات غذاها ناموفق بود.\\n' + snapshot.error.toString())));
      }
      if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator(color: orange)));
      return KitchenPage(data: snapshot.data!);
    },
  );
}

class KitchenPage extends StatefulWidget {
  const KitchenPage({super.key, required this.data});
  final FoodData data;

  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends State<KitchenPage> {
  final Set<String> selected = {};
  final Set<String> favorites = {};
  final Set<String> shopping = {};
  final Map<String, Set<String>> planner = {};
  String activeGroup = 'protein';
  String search = '';
  String activeDay = 'شنبه';
  int navigation = 0;
  bool showResults = false;

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> savedPlanner = {};
    try {
      savedPlanner = jsonDecode(prefs.getString('native.planner') ?? '{}') as Map<String, dynamic>;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      selected.addAll(prefs.getStringList('native.selected') ?? []);
      favorites.addAll(prefs.getStringList('native.favorites') ?? []);
      shopping.addAll(prefs.getStringList('native.shopping') ?? []);
      savedPlanner.forEach((day, ids) {
        if (ids is List) planner[day] = ids.cast<String>().toSet();
      });
    });
  }

  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('native.selected', selected.toList());
    await prefs.setStringList('native.favorites', favorites.toList());
    await prefs.setStringList('native.shopping', shopping.toList());
    await prefs.setString('native.planner', jsonEncode(
      planner.map((day, ids) => MapEntry(day, ids.toList())),
    ));
  }

  Ingredient? ingredient(String id) => widget.data.ingredients[id];

  String normalize(String input) => input
      .toLowerCase()
      .replaceAll('ي', 'ی').replaceAll('ى', 'ی')
      .replaceAll('ك', 'ک').replaceAll('ۀ', 'ه').replaceAll('ة', 'ه')
      .replaceAll('آ', 'ا').replaceAll('أ', 'ا').replaceAll('إ', 'ا')
      .replaceAll('ؤ', 'و').replaceAll('ئ', 'ی')
      .replaceAll('\u200c', '').replaceAll(' ', '').replaceAll('-', '');

  List<Ingredient> get visibleIngredients {
    if (search.trim().isNotEmpty) {
      final query = normalize(search);
      return widget.data.ingredients.values.where((item) => normalize(item.label).contains(query)).toList();
    }
    return widget.data.groups.firstWhere((group) => group.id == activeGroup).items;
  }

  void toggleIngredient(Ingredient item) {
    setState(() {
      if (!selected.add(item.id)) selected.remove(item.id);
    });
    persist();
  }

  void selectVisible(bool value) {
    setState(() {
      for (final item in visibleIngredients) {
        if (value) {
          selected.add(item.id);
        } else {
          selected.remove(item.id);
        }
      }
    });
    persist();
  }

  void clearSelection() {
    setState(() {
      selected.clear();
      showResults = false;
    });
    persist();
  }

  void toggleFavorite(Recipe recipe) {
    setState(() {
      if (!favorites.add(recipe.id)) favorites.remove(recipe.id);
    });
    persist();
  }

  List<String> missing(Recipe recipe) => recipe.need.where((id) => !selected.contains(id)).toList();

  List<Recipe> matching({int? missingCount}) {
    if (selected.isEmpty) return [];
    final items = widget.data.recipes.where((recipe) {
      final count = missing(recipe).length;
      return missingCount == null ? count <= 1 : count == missingCount;
    }).toList();
    items.sort((a, b) {
      final count = missing(a).length.compareTo(missing(b).length);
      return count != 0 ? count : a.minutes.compareTo(b.minutes);
    });
    return items;
  }

  void notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  void addMissing(Recipe recipe) {
    final items = missing(recipe);
    if (items.isEmpty) return notice('همه مواد لازم را داری.');
    setState(() => shopping.addAll(items));
    persist();
    notice(fa(items.length) + ' ماده به لیست خرید اضافه شد.');
  }

  void addToPlan(Recipe recipe) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('برای کدام روز ذخیره شود؟', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            for (final day in weekDays)
              ListTile(
                title: Text(day, textAlign: TextAlign.right),
                leading: const Icon(Icons.calendar_today_outlined, color: orange),
                onTap: () {
                  setState(() => planner.putIfAbsent(day, () => {}).add(recipe.id));
                  persist();
                  Navigator.pop(sheetContext);
                  notice('برای ' + day + ' در برنامه ثبت شد.');
                },
              ),
          ]),
        ),
      ),
    );
  }

  void openRecipe(Recipe recipe) {
    final needed = recipe.need.map((id) => ingredient(id)?.label ?? id).join('، ');
    final optional = recipe.optional.map((id) => ingredient(id)?.label ?? id).join('، ');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFFFDF9),
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .88,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(recipe.emoji, textAlign: TextAlign.center, style: const TextStyle(fontSize: 48)),
              Text(recipe.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              Text(fa(recipe.minutes) + ' دقیقه', textAlign: TextAlign.center, style: const TextStyle(color: muted)),
              const SizedBox(height: 18),
              const Text('مواد لازم', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w900)),
              Text(needed, textAlign: TextAlign.right),
              if (optional.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('مواد اختیاری', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w900)),
                Text(optional, textAlign: TextAlign.right),
              ],
              const SizedBox(height: 18),
              const Text('مراحل پخت', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              for (var i = 0; i < recipe.steps.length; i++)
                Card(child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(radius: 15, backgroundColor: const Color(0xFFFFE4D1), foregroundColor: darkOrange, child: Text(fa(i + 1))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(recipe.steps[i], textAlign: TextAlign.right, style: const TextStyle(height: 1.8))),
                  ]),
                )),
              FilledButton.icon(onPressed: () => addToPlan(recipe), icon: const Icon(Icons.calendar_month), label: const Text('افزودن به برنامه هفتگی')),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const pages = ['آشپزخانه', 'علاقه‌مندی‌ها', 'لیست خرید', 'برنامه هفتگی'];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(pages[navigation], style: const TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            if (navigation == 0 && selected.isNotEmpty)
              IconButton(tooltip: 'پاک‌کردن انتخاب‌ها', onPressed: clearSelection, icon: const Icon(Icons.delete_sweep_outlined)),
          ],
        ),
        body: IndexedStack(index: navigation, children: [
          buildHome(), buildFavorites(), buildShopping(), buildPlanner(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigation,
          onDestinationSelected: (value) => setState(() => navigation = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.restaurant_menu), label: 'آشپزخانه'),
            NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'علاقه‌مندی'),
            NavigationDestination(icon: Icon(Icons.shopping_basket_outlined), label: 'خرید'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'برنامه'),
          ],
        ),
      ),
    );
  }

  Widget buildHome() {
    final visible = visibleIngredients;
    final allSelected = visible.isNotEmpty && visible.every((item) => selected.contains(item.id));
    final recipes = matching();
    final ready = recipes.where((recipe) => missing(recipe).isEmpty).toList();
    final almost = recipes.where((recipe) => missing(recipe).length == 1).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFFF28A45), orange, darkOrange]),
            boxShadow: const [BoxShadow(color: Color(0x33B94D24), blurRadius: 22, offset: Offset(0, 9))],
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🍲', style: TextStyle(fontSize: 38)),
            SizedBox(height: 8),
            Text('امروز چی بپزم؟', style: TextStyle(fontSize: 27, color: Colors.white, fontWeight: FontWeight.w900)),
            Text('مواد داخل خانه را انتخاب کن تا غذاهای مناسب را پیدا کنیم.', style: TextStyle(color: Colors.white, height: 1.8)),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('مواد غذایی خانه', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(
          selected.isEmpty ? 'مواد موجود را لمس کن تا به سینی اضافه شوند.' : fa(selected.length) + ' ماده انتخاب شده',
          key: const ValueKey('selection-summary'),
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 12),
        TextField(
          textDirection: TextDirection.rtl,
          onChanged: (value) => setState(() => search = value),
          decoration: InputDecoration(
            hintText: 'جست‌وجوی ماده غذایی...',
            prefixIcon: const Icon(Icons.search),
            filled: true, fillColor: const Color(0xFFFFFDF9),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        const SizedBox(height: 12),
        if (search.trim().isEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: widget.data.groups.map((group) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                avatar: Text(group.emoji), label: Text(group.title),
                selected: activeGroup == group.id,
                onSelected: (_) => setState(() => activeGroup = group.id),
                selectedColor: const Color(0xFFFFE1CC),
              ),
            )).toList()),
          )
        else
          Align(alignment: Alignment.centerRight, child: Text(fa(visible.length) + ' نتیجه جست‌وجو', style: const TextStyle(color: muted))),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const Padding(padding: EdgeInsets.all(20), child: Text('ماده‌ای پیدا نشد.', textAlign: TextAlign.center))
        else
          Wrap(spacing: 8, runSpacing: 8, children: visible.map((item) => FilterChip(
            key: ValueKey('ingredient-' + item.id),
            avatar: Text(item.emoji, style: const TextStyle(fontSize: 18)),
            label: Text(item.label),
            selected: selected.contains(item.id),
            showCheckmark: true,
            selectedColor: const Color(0xFFFFD9C4),
            checkmarkColor: darkOrange,
            onSelected: (_) => toggleIngredient(item),
            labelStyle: TextStyle(color: selected.contains(item.id) ? darkOrange : ink, fontWeight: FontWeight.w700),
          )).toList()),
        Row(children: [
          TextButton.icon(
            onPressed: visible.isEmpty ? null : () => selectVisible(!allSelected),
            icon: Icon(allSelected ? Icons.remove_done : Icons.done_all),
            label: Text(allSelected ? 'برداشتن همه' : 'انتخاب همه'),
          ),
          const Spacer(),
          TextButton(onPressed: selected.isEmpty ? null : clearSelection, child: const Text('پاک‌کردن انتخاب‌ها')),
        ]),
        if (selected.isNotEmpty)
          Card(child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('سینی مواد · ' + fa(selected.length), style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: selected.map((id) {
                final item = ingredient(id);
                if (item == null) return const SizedBox.shrink();
                return InputChip(avatar: Text(item.emoji), label: Text(item.label), onDeleted: () => toggleIngredient(item));
              }).toList()),
            ]),
          )),
        const SizedBox(height: 8),
        SizedBox(height: 52, child: FilledButton.icon(
          onPressed: selected.isEmpty ? () => notice('اول چند ماده غذایی انتخاب کن.') : () => setState(() => showResults = true),
          icon: const Icon(Icons.restaurant),
          label: const Text('غذا پیشنهاد بده', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        )),
        if (showResults) ...[
          const SizedBox(height: 24),
          buildResults(ready, almost),
        ],
      ]),
    );
  }

  Widget buildResults(List<Recipe> ready, List<Recipe> almost) {
    if (selected.isEmpty) return const Text('برای دیدن پیشنهادها چند ماده انتخاب کن.');
    if (ready.isEmpty && almost.isEmpty) return const Text('با این ترکیب غذایی پیدا نشد. مواد دیگری را هم انتخاب کن.', textAlign: TextAlign.center);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('پیشنهادهای آشپزخانه', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      if (ready.isNotEmpty) ...[
        sectionLabel('آماده برای پخت', ready.length, const Color(0xFF2C7A57)),
        for (final recipe in ready) recipeCard(recipe),
      ],
      if (almost.isNotEmpty) ...[
        sectionLabel('فقط یک ماده کم دارد', almost.length, const Color(0xFFA45A08)),
        for (final recipe in almost) recipeCard(recipe),
      ],
    ]);
  }

  Widget sectionLabel(String title, int count, Color color) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 8),
    child: Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
      const Spacer(),
      Text(fa(count), style: TextStyle(color: color, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget recipeCard(Recipe recipe) {
    final missingIds = missing(recipe);
    final missingNames = missingIds.map((id) => ingredient(id)?.label ?? id).join('، ');
    final saved = favorites.contains(recipe.id);
    return Card(child: Padding(
      padding: const EdgeInsets.all(13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(recipe.emoji, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(recipe.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Text(fa(recipe.minutes) + ' دقیقه', style: const TextStyle(color: muted, fontSize: 12)),
          ])),
          IconButton(
            tooltip: saved ? 'حذف از علاقه‌مندی' : 'ذخیره در علاقه‌مندی',
            onPressed: () => toggleFavorite(recipe),
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? orange : muted),
          ),
        ]),
        Text(missingIds.isEmpty ? 'همه مواد لازم را داری.' : 'ماده کم: ' + missingNames,
          style: TextStyle(color: missingIds.isEmpty ? const Color(0xFF2C7A57) : const Color(0xFFA45A08), fontWeight: FontWeight.w700)),
        Wrap(spacing: 6, children: [
          TextButton.icon(onPressed: () => openRecipe(recipe), icon: const Icon(Icons.menu_book_outlined, size: 18), label: const Text('مراحل پخت')),
          if (missingIds.isNotEmpty)
            TextButton.icon(onPressed: () => addMissing(recipe), icon: const Icon(Icons.add_shopping_cart, size: 18), label: const Text('افزودن به خرید')),
          TextButton.icon(onPressed: () => addToPlan(recipe), icon: const Icon(Icons.calendar_month_outlined, size: 18), label: const Text('برنامه هفتگی')),
        ]),
      ]),
    ));
  }

  Widget simplePage(String title, IconData icon, String empty, List<Widget> children, {Widget? header}) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        CircleAvatar(backgroundColor: const Color(0xFFFFE4D1), foregroundColor: darkOrange, child: Icon(icon)),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 16),
      if (header != null) header,
      if (children.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 18), child: Text(empty, textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.8)))
      else ...children,
    ]),
  );

  Widget buildFavorites() {
    final items = widget.data.recipes.where((recipe) => favorites.contains(recipe.id)).toList();
    return simplePage('غذاهای ذخیره‌شده', Icons.favorite, 'هنوز غذایی ذخیره نکرده‌ای. روی قلب هر غذا بزن.',
      [for (final recipe in items) recipeCard(recipe)]);
  }

  Widget buildShopping() {
    final items = shopping.map(ingredient).whereType<Ingredient>().toList()
      ..sort((a, b) => a.label.compareTo(b.label));
    return simplePage('مواد موردنیاز', Icons.shopping_basket_outlined,
      'لیست خرید خالی است. از غذاهایی که یک ماده کم دارند، مواد را اضافه کن.',
      [
        for (final item in items)
          Card(child: CheckboxListTile(
            value: false,
            onChanged: (_) { setState(() => shopping.remove(item.id)); persist(); },
            secondary: Text(item.emoji, style: const TextStyle(fontSize: 23)),
            title: Text(item.label, textAlign: TextAlign.right),
            controlAffinity: ListTileControlAffinity.leading,
          )),
        if (items.isNotEmpty)
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(
            onPressed: () { setState(() => shopping.clear()); persist(); },
            icon: const Icon(Icons.delete_outline), label: const Text('خالی‌کردن لیست'),
          )),
      ]);
  }

  Widget buildPlanner() {
    final ids = planner[activeDay] ?? <String>{};
    final items = widget.data.recipes.where((recipe) => ids.contains(recipe.id)).toList();
    return simplePage('برنامه غذایی هفته', Icons.calendar_month, 'برای این روز غذایی ثبت نشده است.',
      [for (final recipe in items) recipeCard(recipe)],
      header: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<String>(
          initialValue: activeDay,
          decoration: InputDecoration(labelText: 'روز موردنظر', filled: true, fillColor: const Color(0xFFFFFDF9), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          items: weekDays.map((day) => DropdownMenuItem(value: day, child: Text(day))).toList(),
          onChanged: (day) => setState(() => activeDay = day ?? activeDay),
        ),
      ));
  }
}
