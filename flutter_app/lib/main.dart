import 'dart:convert';
import 'dart:math';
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
const categoryLabels = <String, String>{
  'breakfast': 'صبحانه', 'main': 'غذای اصلی', 'stew': 'خورش', 'soup': 'آش و سوپ',
  'salad': 'سالاد و پیش‌غذا', 'side': 'مخلفات', 'dessert': 'دسر و شیرینی', 'drink': 'نوشیدنی',
};
const categoryColors = <String, Color>{
  'breakfast': Color(0xFFE59A35), 'main': Color(0xFFE2532B), 'stew': Color(0xFF9E4935),
  'soup': Color(0xFFC87828), 'salad': Color(0xFF39815B), 'side': Color(0xFF9A7430),
  'dessert': Color(0xFFB84A68), 'drink': Color(0xFF438D9A),
};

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
  const ChiBepazamApp({super.key, this.data});

  final FoodData? data;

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
    home: data == null ? const FoodLoader() : KitchenPage(data: data!),
  );
}

class FoodLoader extends StatefulWidget {
  const FoodLoader({super.key});

  @override
  State<FoodLoader> createState() => _FoodLoaderState();
}

class _FoodLoaderState extends State<FoodLoader> {
  late final Future<FoodData> _foodData = _load();

  Future<FoodData> _load() async {
    final raw = await rootBundle.loadString('assets/food_data.json');
    return FoodData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FoodData>(
    future: _foodData,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'بارگذاری اطلاعات غذاها ناموفق بود.\\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: orange)),
        );
      }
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
  String resultMode = 'all';
  String recipeCategory = 'all';
  final Set<String> checkedShopping = {};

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
      checkedShopping.addAll(prefs.getStringList('native.shopping.checked') ?? []);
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
    await prefs.setStringList('native.shopping.checked', checkedShopping.toList());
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
      resultMode = 'all';
      recipeCategory = 'all';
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
    setState(() { shopping.addAll(items); checkedShopping.removeAll(items); });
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

  void surpriseMe() {
    final candidates = matching();
    if (candidates.isEmpty) {
      notice('اول مواد غذایی را انتخاب کن تا یک پیشنهاد مناسب پیدا کنم.');
      return;
    }
    openRecipe(candidates[Random().nextInt(candidates.length)]);
  }

  void toggleShoppingDone(Ingredient item, bool checked) {
    setState(() {
      if (checked) { checkedShopping.add(item.id); } else { checkedShopping.remove(item.id); }
    });
    persist();
  }

  void clearCompletedShopping() {
    setState(() { shopping.removeAll(checkedShopping); checkedShopping.clear(); });
    persist();
    notice('مواد تهیه‌شده پاک شدند.');
  }

  void removeFromPlan(String day, Recipe recipe) {
    setState(() {
      planner[day]?.remove(recipe.id);
      if (planner[day]?.isEmpty ?? false) planner.remove(day);
    });
    persist();
    notice('از برنامه هفتگی حذف شد.');
  }

  Widget _heroMetric(IconData icon, String value, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: Colors.white.withValues(alpha: .16)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white, size: 15),
      const SizedBox(width: 5),
      Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: Color(0xFFFFF4EA), fontSize: 10, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _ingredientTile(Ingredient item) {
    final active = selected.contains(item.id);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFFFE3D3) : const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: active ? orange.withValues(alpha: .55) : const Color(0xFFEADCCB)),
        boxShadow: [BoxShadow(
          color: active ? orange.withValues(alpha: .10) : const Color(0x10000000),
          blurRadius: active ? 13 : 7, offset: const Offset(0, 4),
        )],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('ingredient-${item.id}'),
          borderRadius: BorderRadius.circular(17),
          onTap: () => toggleIngredient(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(children: [
              Container(
                width: 39, height: 39, alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? orange.withValues(alpha: .13) : const Color(0xFFFFF1E4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(item.emoji, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(color: active ? darkOrange : ink, fontSize: 12, fontWeight: FontWeight.w800))),
              const SizedBox(width: 3),
              Icon(active ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                size: 18, color: active ? orange : const Color(0xFFB8A18C)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['آشپزخانه', 'علاقه‌مندی‌ها', 'لیست خرید', 'برنامه هفتگی'];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 68, titleSpacing: 16,
          title: Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                  colors: [Color(0xFFF28A45), orange, darkOrange]),
                boxShadow: const [BoxShadow(color: Color(0x33B94D24), blurRadius: 12, offset: Offset(0, 5))],
              ),
              child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 23),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(titles[navigation], maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: ink)),
                const Text('آشپزخانه هوشمند خانه', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          actions: [
            if (navigation == 0 && selected.isNotEmpty)
              Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFFFE5D4), borderRadius: BorderRadius.circular(30)),
                child: Text('${fa(selected.length)} انتخاب', style: const TextStyle(color: darkOrange, fontSize: 11, fontWeight: FontWeight.w900)),
              )),
            IconButton(tooltip: 'علاقه‌مندی‌ها', onPressed: () => setState(() => navigation = 1),
              icon: const Icon(Icons.favorite_border_rounded, color: darkOrange)),
          ],
        ),
        body: IndexedStack(index: navigation, children: [
          buildHome(), buildFavorites(), buildShopping(), buildPlanner(),
        ]),
        bottomNavigationBar: NavigationBar(
          height: 70, selectedIndex: navigation,
          onDestinationSelected: (value) => setState(() => navigation = value),
          backgroundColor: const Color(0xFFFFFDF9),
          indicatorColor: const Color(0xFFFFE3D2),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.restaurant_menu_rounded), selectedIcon: Icon(Icons.restaurant_rounded), label: 'آشپزخانه'),
            NavigationDestination(icon: Icon(Icons.favorite_border_rounded), selectedIcon: Icon(Icons.favorite_rounded), label: 'علاقه‌مندی'),
            NavigationDestination(icon: Icon(Icons.shopping_basket_outlined), selectedIcon: Icon(Icons.shopping_basket_rounded), label: 'خرید'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'برنامه'),
          ],
        ),
      ),
    );
  }

  Widget buildHome() {
    final visible = visibleIngredients;
    final allSelected = visible.isNotEmpty && visible.every((item) => selected.contains(item.id));
    final candidates = matching();
    final ready = candidates.where((recipe) => missing(recipe).isEmpty).toList();
    final almost = candidates.where((recipe) => missing(recipe).length == 1).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
              colors: [Color(0xFFFFA65E), Color(0xFFE95B2E), Color(0xFFB93618)]),
            boxShadow: const [BoxShadow(color: Color(0x35B94D24), blurRadius: 25, offset: Offset(0, 12))],
          ),
          child: Stack(children: [
            PositionedDirectional(end: -10, top: -14,
              child: Icon(Icons.restaurant_rounded, size: 125, color: Colors.white.withValues(alpha: .10))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(30)),
                child: const Text('امروز، خوشمزه‌تر از همیشه', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 12),
              const Text('امروز چی بپزم؟', style: TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.w900, height: 1.4)),
              const SizedBox(height: 5),
              const Text('مواد داخل خانه را انتخاب کن؛ ما بهترین پیشنهادها را پیدا می‌کنیم.',
                style: TextStyle(color: Color(0xFFFFF5ED), height: 1.9, fontSize: 13)),
              const SizedBox(height: 18),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _heroMetric(Icons.menu_book_rounded, fa(widget.data.recipes.length), 'دستور غذا'),
                _heroMetric(Icons.inventory_2_rounded, fa(widget.data.ingredients.length), 'ماده غذایی'),
                _heroMetric(Icons.favorite_rounded, fa(favorites.length), 'علاقه‌مندی'),
              ]),
            ]),
          ]),
        ),
        const SizedBox(height: 24),
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مواد غذایی خانه', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
            Text('هر چیزی که داری انتخاب کن', style: TextStyle(color: muted, fontSize: 12)),
          ])),
          if (selected.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(color: const Color(0xFFFFE5D4), borderRadius: BorderRadius.circular(30)),
              child: Text('${fa(selected.length)} انتخاب', style: const TextStyle(color: darkOrange, fontWeight: FontWeight.w900, fontSize: 11)),
            ),
        ]),
        const SizedBox(height: 13),
        TextField(
          textDirection: TextDirection.rtl,
          onChanged: (value) => setState(() => search = value),
          decoration: InputDecoration(
            hintText: 'جست‌وجوی ماده غذایی...',
            hintStyle: const TextStyle(color: Color(0xFFAD9A8A), fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, color: orange),
            suffixIcon: search.isEmpty ? null : IconButton(
              tooltip: 'پاک‌کردن جست‌وجو', onPressed: () => setState(() => search = ''),
              icon: const Icon(Icons.close_rounded)),
            filled: true, fillColor: const Color(0xFFFFFDF9),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFEADCCB))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFEADCCB))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: orange, width: 1.5)),
          ),
        ),
        const SizedBox(height: 13),
        if (search.trim().isEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: widget.data.groups.map((group) {
              final active = activeGroup == group.id;
              final count = group.items.where((item) => selected.contains(item.id)).length;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Text(group.emoji),
                  label: Text(count == 0 ? group.title : '${group.title} · ${fa(count)}'),
                  selected: active, onSelected: (_) => setState(() => activeGroup = group.id),
                  showCheckmark: false, selectedColor: const Color(0xFFFFE1CC),
                  backgroundColor: const Color(0xFFFFFDF9),
                  side: BorderSide(color: active ? orange.withValues(alpha: .45) : const Color(0xFFEADCCB)),
                  labelStyle: TextStyle(color: active ? darkOrange : ink, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              );
            }).toList()),
          )
        else
          Align(alignment: Alignment.centerRight,
            child: Text('${fa(visible.length)} نتیجه جست‌وجو', style: const TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w700))),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: const Color(0xFFFFFDF9), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEADCCB))),
            child: const Column(children: [
              Text('🔎', style: TextStyle(fontSize: 34)),
              SizedBox(height: 8),
              Text('چیزی پیدا نشد', style: TextStyle(fontWeight: FontWeight.w900)),
              Text('نام ماده را کوتاه‌تر یا با املای دیگری جست‌وجو کن.',
                textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
            ]),
          )
        else
          GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: visible.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisExtent: 64, crossAxisSpacing: 9, mainAxisSpacing: 9),
            itemBuilder: (context, index) => _ingredientTile(visible[index]),
          ),
        const SizedBox(height: 12),
        Row(children: [
          TextButton.icon(
            onPressed: visible.isEmpty ? null : () => selectVisible(!allSelected),
            icon: Icon(allSelected ? Icons.remove_done_rounded : Icons.done_all_rounded, size: 18),
            label: Text(allSelected ? 'برداشتن همه' : 'انتخاب همه')),
          const Spacer(),
          TextButton.icon(onPressed: selected.isEmpty ? null : clearSelection,
            icon: const Icon(Icons.delete_outline_rounded, size: 17), label: const Text('پاک‌کردن')),
        ]),
        if (selected.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: const Color(0xFFFFF9F1), borderRadius: BorderRadius.circular(21),
              border: Border.all(color: const Color(0xFFEBCBA9))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.shopping_basket_rounded, color: darkOrange, size: 19),
                const SizedBox(width: 7),
                Expanded(
                  child: Text('سینی مواد شما · ${fa(selected.length)}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                ),
                const SizedBox(width: 8),
                const Text('آمادهٔ پیشنهاد', style: TextStyle(color: muted, fontSize: 10)),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: selected.map((id) {
                final item = ingredient(id);
                if (item == null) return const SizedBox.shrink();
                return InputChip(
                  avatar: Text(item.emoji, style: const TextStyle(fontSize: 15)),
                  label: Text(item.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  onDeleted: () => toggleIngredient(item), deleteIconColor: darkOrange,
                  backgroundColor: Colors.white, side: const BorderSide(color: Color(0xFFEADCCB)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList()),
            ]),
          ),
        const SizedBox(height: 13),
        Row(children: [
          Expanded(flex: 3, child: SizedBox(height: 54, child: FilledButton.icon(
            onPressed: selected.isEmpty ? () => notice('اول چند ماده غذایی انتخاب کن.') :
              () => setState(() { showResults = true; resultMode = 'all'; }),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('غذا پیشنهاد بده', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
            style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)), elevation: 3),
          ))),
          const SizedBox(width: 9),
          Expanded(flex: 2, child: SizedBox(height: 54, child: OutlinedButton.icon(
            onPressed: selected.isEmpty ? null : surpriseMe,
            icon: const Icon(Icons.casino_outlined, size: 18),
            label: const Text('غافلگیرم کن', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            style: OutlinedButton.styleFrom(foregroundColor: darkOrange,
              side: const BorderSide(color: Color(0xFFE7B58E)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
          ))),
        ]),
        if (showResults) ...[
          const SizedBox(height: 25), buildResults(ready, almost),
        ],
      ]),
    );
  }

  Widget buildResults(List<Recipe> ready, List<Recipe> almost) {
    final filteredReady = recipeCategory == 'all' ? ready : ready.where((r) => r.category == recipeCategory).toList();
    final filteredAlmost = recipeCategory == 'all' ? almost : almost.where((r) => r.category == recipeCategory).toList();
    final count = filteredReady.length + filteredAlmost.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('پیشنهادهای مخصوص تو', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          Text('بر اساس مواد انتخاب‌شده', style: TextStyle(color: muted, fontSize: 11)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(color: const Color(0xFFE7F4EC), borderRadius: BorderRadius.circular(30)),
          child: Text('${fa(count)} غذا', style: const TextStyle(color: Color(0xFF2C7A57), fontWeight: FontWeight.w900, fontSize: 11)),
        ),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 7, runSpacing: 7, children: [
        _resultFilterChip('all', 'همه', ready.length + almost.length),
        _resultFilterChip('ready', 'آماده پخت', ready.length),
        _resultFilterChip('almost', 'یک ماده کم', almost.length),
      ]),
      const SizedBox(height: 10),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _categoryChip('all', 'همه دسته‌ها'),
        for (final entry in categoryLabels.entries) _categoryChip(entry.key, entry.value),
      ])),
      const SizedBox(height: 15),
      if (count == 0)
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: const Color(0xFFFFFDF9), borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEADCCB))),
          child: const Column(children: [
            Text('🍽️', style: TextStyle(fontSize: 38)),
            SizedBox(height: 8),
            Text('برای این فیلتر غذایی پیدا نشد', style: TextStyle(fontWeight: FontWeight.w900)),
            Text('دستهٔ دیگری را انتخاب کن یا مواد بیشتری اضافه کن.',
              textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
          ]),
        )
      else ...[
        if (resultMode != 'almost' && filteredReady.isNotEmpty) ...[
          sectionLabel('آماده برای پخت', filteredReady.length, const Color(0xFF2C7A57)),
          for (final recipe in filteredReady) recipeCard(recipe),
        ],
        if (resultMode != 'ready' && filteredAlmost.isNotEmpty) ...[
          sectionLabel('فقط یک ماده کم دارد', filteredAlmost.length, const Color(0xFFA45A08)),
          for (final recipe in filteredAlmost) recipeCard(recipe),
        ],
      ],
    ]);
  }

  Widget _resultFilterChip(String value, String label, int count) {
    final active = resultMode == value;
    return ChoiceChip(
      selected: active, onSelected: (_) => setState(() => resultMode = value),
      showCheckmark: false, label: Text('$label · ${fa(count)}'),
      selectedColor: const Color(0xFFFFE1CC), backgroundColor: const Color(0xFFFFFDF9),
      side: BorderSide(color: active ? orange.withValues(alpha: .5) : const Color(0xFFEADCCB)),
      labelStyle: TextStyle(color: active ? darkOrange : ink, fontSize: 11, fontWeight: FontWeight.w800),
    );
  }

  Widget _categoryChip(String value, String label) {
    final active = recipeCategory == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: ChoiceChip(
        selected: active, onSelected: (_) => setState(() => recipeCategory = value),
        showCheckmark: false, label: Text(label), selectedColor: const Color(0xFFE7F4EC),
        backgroundColor: const Color(0xFFFFFDF9),
        side: BorderSide(color: active ? const Color(0xFF7BB28D) : const Color(0xFFEADCCB)),
        labelStyle: TextStyle(color: active ? const Color(0xFF286B48) : ink, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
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
    final color = categoryColors[recipe.category] ?? orange;
    final category = categoryLabels[recipe.category] ?? 'غذا';
    final isReady = missingIds.isEmpty;
    return Card(
      clipBehavior: Clip.antiAlias, margin: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft,
            colors: [color.withValues(alpha: .15), color.withValues(alpha: .035)])),
          child: Row(children: [
            Container(
              width: 58, height: 58, alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 3))]),
              child: Text(recipe.emoji, style: const TextStyle(fontSize: 34)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(recipe.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: ink)),
              const SizedBox(height: 5),
              Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(category, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
                const Text('•', style: TextStyle(color: muted)),
                const Icon(Icons.schedule_rounded, size: 12, color: muted),
                Text('${fa(recipe.minutes)} دقیقه', style: const TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
            ])),
            IconButton(
              tooltip: saved ? 'حذف از علاقه‌مندی' : 'ذخیره در علاقه‌مندی',
              onPressed: () => toggleFavorite(recipe),
              icon: Icon(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: saved ? darkOrange : muted, size: 21),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: isReady ? const Color(0xFFE9F5ED) : const Color(0xFFFFF2DF),
                borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(isReady ? Icons.check_circle_rounded : Icons.shopping_bag_outlined, size: 16,
                  color: isReady ? const Color(0xFF2C7A57) : const Color(0xFFA45A08)),
                const SizedBox(width: 7),
                Expanded(child: Text(isReady ? 'همه مواد لازم را داری!' : 'مادهٔ موردنیاز: $missingNames',
                  style: TextStyle(color: isReady ? const Color(0xFF286B48) : const Color(0xFF8A520B),
                    fontSize: 11, fontWeight: FontWeight.w800))),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final id in recipe.need.take(5))
                if (ingredient(id) != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFFF8F0E7), borderRadius: BorderRadius.circular(20)),
                    child: Text('${ingredient(id)!.emoji} ${ingredient(id)!.label}',
                      style: const TextStyle(fontSize: 10, color: ink, fontWeight: FontWeight.w600)),
                  ),
              if (recipe.need.length > 5)
                Text('+ ${fa(recipe.need.length - 5)} مورد دیگر', style: const TextStyle(color: muted, fontSize: 10)),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 4, runSpacing: 2, children: [
              TextButton.icon(onPressed: () => openRecipe(recipe),
                icon: const Icon(Icons.menu_book_rounded, size: 17), label: const Text('دستور پخت')),
              if (missingIds.isNotEmpty)
                TextButton.icon(onPressed: () => addMissing(recipe),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 17), label: const Text('لیست خرید')),
              TextButton.icon(onPressed: () => addToPlan(recipe),
                icon: const Icon(Icons.calendar_month_rounded, size: 17), label: const Text('برنامه هفتگی')),
            ]),
          ]),
        ),
      ]),
    );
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
    final completed = items.where((item) => checkedShopping.contains(item.id)).length;
    return simplePage('لیست خرید من', Icons.shopping_basket_rounded,
      'لیست خریدت هنوز خالی است. از پیشنهاد غذاها مواد کمبود را اضافه کن.',
      [
        if (items.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [Color(0xFF38845D), Color(0xFF246344)])),
            child: Row(children: [
              const Icon(Icons.task_alt_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('خریدت رو به راهه!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                Text('${fa(completed)} از ${fa(items.length)} مورد تهیه شده',
                  style: const TextStyle(color: Color(0xFFDDF1E4), fontSize: 11)),
              ])),
              Text('${fa(completed * 100 ~/ items.length)}٪',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
            ]),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(value: completed / items.length, minHeight: 8,
              backgroundColor: const Color(0xFFE8DDCF), color: const Color(0xFF38845D)),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Card(child: CheckboxListTile(
              value: checkedShopping.contains(item.id),
              onChanged: (value) => toggleShoppingDone(item, value ?? false),
              secondary: Container(width: 42, height: 42, alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFFFF0E2), borderRadius: BorderRadius.circular(13)),
                child: Text(item.emoji, style: const TextStyle(fontSize: 22))),
              title: Text(item.label, textAlign: TextAlign.right,
                style: TextStyle(fontWeight: FontWeight.w800,
                  decoration: checkedShopping.contains(item.id) ? TextDecoration.lineThrough : TextDecoration.none,
                  color: checkedShopping.contains(item.id) ? muted : ink)),
              subtitle: Text(checkedShopping.contains(item.id) ? 'تهیه شده' : 'در فهرست خرید',
                textAlign: TextAlign.right, style: const TextStyle(fontSize: 10, color: muted)),
              controlAffinity: ListTileControlAffinity.leading, activeColor: const Color(0xFF38845D),
            )),
          Row(children: [
            if (completed > 0)
              TextButton.icon(onPressed: clearCompletedShopping,
                icon: const Icon(Icons.done_all_rounded, size: 17), label: const Text('پاک‌کردن تهیه‌شده‌ها')),
            const Spacer(),
            TextButton.icon(
              onPressed: () { setState(() { shopping.clear(); checkedShopping.clear(); }); persist(); },
              icon: const Icon(Icons.delete_outline_rounded, size: 17), label: const Text('خالی‌کردن')),
          ]),
        ],
      ]);
  }

  Widget buildPlanner() {
    final ids = planner[activeDay] ?? <String>{};
    final items = widget.data.recipes.where((recipe) => ids.contains(recipe.id)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final total = planner.values.fold<int>(0, (sum, dayItems) => sum + dayItems.length);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF586E9B), Color(0xFF34496F)])),
          child: Row(children: [
            const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 34),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('برنامه‌ریز خوشمزهٔ هفته', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
              Text('${fa(total)} وعده در برنامه ثبت شده', style: const TextStyle(color: Color(0xFFE1E8F4), fontSize: 11)),
            ])),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('روز هفته را انتخاب کن', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 11),
        Wrap(spacing: 7, runSpacing: 7, children: weekDays.map((day) {
          final active = activeDay == day;
          final count = planner[day]?.length ?? 0;
          return ChoiceChip(
            selected: active, onSelected: (_) => setState(() => activeDay = day), showCheckmark: false,
            label: Text(count == 0 ? day : '$day · ${fa(count)}'),
            selectedColor: const Color(0xFFE2EAF8), backgroundColor: const Color(0xFFFFFDF9),
            side: BorderSide(color: active ? const Color(0xFF8298C2) : const Color(0xFFEADCCB)),
            labelStyle: TextStyle(color: active ? const Color(0xFF34496F) : ink, fontWeight: FontWeight.w800, fontSize: 11),
          );
        }).toList()),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Text(activeDay, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
          Text('${fa(items.length)} غذا', style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 22),
            decoration: BoxDecoration(color: const Color(0xFFFFFDF9), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEADCCB))),
            child: const Column(children: [
              Text('🥘', style: TextStyle(fontSize: 40)),
              SizedBox(height: 9),
              Text('برای این روز غذایی نچیدی', style: TextStyle(fontWeight: FontWeight.w900)),
              Text('از کارت هر غذا، آن را به برنامه هفتگی اضافه کن.',
                textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
            ]),
          )
        else
          for (final recipe in items)
            Stack(children: [
              recipeCard(recipe),
              PositionedDirectional(
                top: 4, start: 4,
                child: IconButton(tooltip: 'حذف از برنامه',
                  onPressed: () => removeFromPlan(activeDay, recipe),
                  icon: const Icon(Icons.close_rounded, color: darkOrange, size: 19)),
              ),
            ]),
      ]),
    );
  }

}
