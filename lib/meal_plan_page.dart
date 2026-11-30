import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'grocery_page.dart';
import 'login_page.dart';
import 'recipe_detail_page.dart';

class MealPlanPage extends StatefulWidget {
  const MealPlanPage({super.key});

  @override
  State<MealPlanPage> createState() => _MealPlanPageState();
}

class _MealPlanPageState extends State<MealPlanPage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _bgColor = const Color(0xFFFAF9F9);

  int _weekOffset = 0;
  int _selectedDayIndex = 0;
  bool _isBuildingGrocery = false;

  static const List<String> _dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _fullDayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<Map<String, String>> _mealSlots = [
    {'key': 'breakfast', 'label': 'BREAKFAST · 8:00 AM'},
    {'key': 'lunch', 'label': 'LUNCH · 1:00 PM'},
    {'key': 'dinner', 'label': 'DINNER · 7:30 PM'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedDayIndex = DateTime.now().weekday - 1;
  }

  List<DateTime> get _weekDates {
    final now = DateTime.now();
    final monday = now
        .subtract(Duration(days: now.weekday - 1))
        .add(Duration(days: _weekOffset * 7));
    return List.generate(7, (i) => DateTime(monday.year, monday.month, monday.day + i));
  }

  String _dateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  int _parseCalories(String raw) {
    final match = RegExp(r'\d+').firstMatch(raw);
    return match != null ? (int.tryParse(match.group(0)!) ?? 0) : 0;
  }

  Future<void> _pickMealForSlot({
    required User user,
    required DateTime date,
    required String slotKey,
    required String slotLabel,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  height: 4,
                  width: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pick $slotKey',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        slotLabel.split('·').last.trim(),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('recipes')
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(color: _primaryColor),
                        );
                      }

                      final docs = (snap.data?.docs ?? []).where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final status = data['status']?.toString().toLowerCase();
                        return status == null ||
                            status.isEmpty ||
                            status == 'approved';
                      }).toList();

                      if (docs.isEmpty) {
                        return const Center(
                          child: Text('No recipes available yet.'),
                        );
                      }

                      return ListView.builder(
                        controller: scrollController,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final title =
                              data['title']?.toString() ?? 'Untitled Recipe';
                          final time = data['time']?.toString() ?? '30 min';
                          final calories =
                              data['calories']?.toString() ?? '280 kcal';
                          final imageUrl =
                              data['imageUrl']?.toString() ?? '';
                          final ingredients = data['ingredients'] is List
                              ? List<dynamic>.from(data['ingredients'])
                              : <dynamic>[];

                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        width: 50,
                                        height: 50,
                                        color: const Color(0xFFF3EAEB),
                                        child: Icon(
                                          Icons.restaurant,
                                          color: _primaryColor,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 50,
                                      height: 50,
                                      color: const Color(0xFFF3EAEB),
                                      child: Icon(
                                        Icons.restaurant,
                                        color: _primaryColor,
                                      ),
                                    ),
                            ),
                            title: Text(
                              title,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text('$time · $calories'),
                            trailing: Icon(
                              Icons.add_circle_outline,
                              color: _primaryColor,
                            ),
                            onTap: () async {
                              Navigator.pop(sheetContext);
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user.uid)
                                  .collection('meal_plans')
                                  .doc(_dateKey(date))
                                  .set({
                                'date': _dateKey(date),
                                slotKey: {
                                  'recipeId': doc.id,
                                  'title': title,
                                  'time': time,
                                  'calories': calories,
                                  'imageUrl': imageUrl,
                                  'ingredients': ingredients,
                                },
                                'updatedAt': FieldValue.serverTimestamp(),
                              }, SetOptions(merge: true));
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _removeMealFromSlot({
    required User user,
    required DateTime date,
    required String slotKey,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('meal_plans')
        .doc(_dateKey(date))
        .update({slotKey: FieldValue.delete()});
  }

  Future<void> _buildGroceryListFromMeals(
    User user,
    Map<String, dynamic> dayPlan,
  ) async {
    final List<Map<String, String>> toAdd = [];

    for (final slot in _mealSlots) {
      final meal = dayPlan[slot['key']];
      if (meal is Map<String, dynamic> && meal['ingredients'] is List) {
        final recipeTitle = meal['title']?.toString() ?? 'Planned meal';
        for (final raw in meal['ingredients'] as List) {
          if (raw is Map) {
            final name = raw['name']?.toString() ?? '';
            if (name.isNotEmpty) {
              toAdd.add({
                'name': name,
                'amount': raw['amount']?.toString() ?? '',
                'recipeTitle': recipeTitle,
              });
            }
          } else {
            final str = raw.toString().trim();
            if (str.isNotEmpty) {
              toAdd.add({
                'name': str,
                'amount': '',
                'recipeTitle': recipeTitle,
              });
            }
          }
        }
      }
    }

    if (toAdd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plan at least one recipe with ingredients first.'),
        ),
      );
      return;
    }

    setState(() => _isBuildingGrocery = true);
    try {
      final batch = FirebaseFirestore.instance.batch();
      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('grocery_items');

      for (final ing in toAdd) {
        final docId = '${ing['recipeTitle']}_${ing['name']}'
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
        batch.set(col.doc(docId), {
          'name': ing['name'],
          'amount': ing['amount'] ?? '',
          'isChecked': false,
          'recipeTitle': ing['recipeTitle'],
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${toAdd.length} ingredients to Grocery List!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const GroceryPage()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error building grocery list: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBuildingGrocery = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final dates = _weekDates;
    final selectedDate = dates[_selectedDayIndex];
    final firstDate = dates.first;
    final lastDate = dates.last;
    final String rangeTitle =
        '${firstDate.day}–${lastDate.day} ${_monthNames[lastDate.month - 1]} ${lastDate.year}';

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Plan your week',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: user == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 72,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Log in to plan your weekly meals.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        );
                      },
                      child: const Text('Log in'),
                    ),
                  ],
                ),
              ),
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('meal_plans')
                  .doc(_dateKey(selectedDate))
                  .snapshots(),
              builder: (context, snapshot) {
                final dayPlan =
                    (snapshot.data?.data() as Map<String, dynamic>?) ?? {};

                int plannedCount = 0;
                int totalKcal = 0;
                int totalIngredients = 0;

                for (final slot in _mealSlots) {
                  final meal = dayPlan[slot['key']];
                  if (meal is Map<String, dynamic>) {
                    plannedCount++;
                    totalKcal +=
                        _parseCalories(meal['calories']?.toString() ?? '');
                    if (meal['ingredients'] is List) {
                      totalIngredients += (meal['ingredients'] as List).length;
                    }
                  }
                }

                final int estProtein = (totalKcal * 0.28 / 4).round();
                final int estCarbs = (totalKcal * 0.44 / 4).round();
                final int estFat = (totalKcal * 0.28 / 9).round();

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                GestureDetector(
                                  onTap: () => setState(() => _weekOffset--),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.chevron_left,
                                        size: 20,
                                        color: _primaryColor,
                                      ),
                                      Text(
                                        rangeTitle,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(() => _weekOffset++),
                                  child: Row(
                                    children: [
                                      Text(
                                        'Next week',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: _primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 20,
                                        color: _primaryColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(dates.length, (index) {
                                final isSelected = _selectedDayIndex == index;
                                final date = dates[index];
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedDayIndex = index),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _primaryColor
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          _dayNames[date.weekday - 1],
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isSelected
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${date.day}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? Colors.white
                                                : Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              '${_fullDayNames[selectedDate.weekday - 1]}’s menu',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$plannedCount meals planned · tap any slot to assign',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ..._mealSlots.map((slot) {
                              final slotKey = slot['key']!;
                              final slotLabel = slot['label']!;
                              final meal = dayPlan[slotKey];

                              if (meal is Map<String, dynamic>) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: _buildFilledMealCard(
                                    user: user,
                                    date: selectedDate,
                                    slotKey: slotKey,
                                    slotLabel: slotLabel,
                                    meal: meal,
                                  ),
                                );
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: _buildEmptyMealCard(
                                  user: user,
                                  date: selectedDate,
                                  slotKey: slotKey,
                                  slotLabel: slotLabel,
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9EBEC),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Planned meal totals',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      Text(
                                        '$totalKcal kcal',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: _primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Est. Protein $estProtein g · Carbs $estCarbs g · Fat $estFat g',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Meals only; snacks and drinks are not included.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(20.0),
                      decoration: BoxDecoration(
                        color: _bgColor,
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: SafeArea(
                        child: SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            onPressed: _isBuildingGrocery
                                ? null
                                : () => _buildGroceryListFromMeals(user, dayPlan),
                            child: _isBuildingGrocery
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'Build grocery list · $totalIngredients ingredients',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildEmptyMealCard({
    required User user,
    required DateTime date,
    required String slotKey,
    required String slotLabel,
  }) {
    return GestureDetector(
      onTap: () => _pickMealForSlot(
        user: user,
        date: date,
        slotKey: slotKey,
        slotLabel: slotLabel,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF9EBEC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.add, color: _primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slotLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to add $slotKey recipe',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilledMealCard({
    required User user,
    required DateTime date,
    required String slotKey,
    required String slotLabel,
    required Map<String, dynamic> meal,
  }) {
    final String recipeId = meal['recipeId']?.toString() ?? '';
    final String title = meal['title']?.toString() ?? 'Planned Meal';
    final String time = meal['time']?.toString() ?? '30 min';
    final String calories = meal['calories']?.toString() ?? '280 kcal';
    final String imageUrl = meal['imageUrl']?.toString() ?? '';

    return GestureDetector(
      onTap: () {
        if (recipeId.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RecipeDetailPage(recipeId: recipeId),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      height: 64,
                      width: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 64,
                        width: 64,
                        color: const Color(0xFFF3EAEB),
                        child: Icon(Icons.restaurant, color: _primaryColor),
                      ),
                    )
                  : Container(
                      height: 64,
                      width: 64,
                      color: const Color(0xFFF3EAEB),
                      child: Icon(Icons.restaurant, color: _primaryColor),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slotLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$time · $calories',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close, color: Colors.grey.shade400, size: 20),
              onPressed: () => _removeMealFromSlot(
                user: user,
                date: date,
                slotKey: slotKey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
