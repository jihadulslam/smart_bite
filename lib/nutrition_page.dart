
import 'package:flutter/material.dart';
import 'explore_page.dart';
import 'grocery_page.dart';
import 'saved_page.dart';
import 'profile_page.dart';

class NutritionPage extends StatefulWidget {
  final String title;
  final String imageUrl;
  final String calories;
  final String servings;
  final List<String> healthTags;
  final Map<String, dynamic>? nutritionData;

  const NutritionPage({
    super.key,
    this.title = 'Sylheti lemon chicken',
    this.imageUrl =
    'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=200',
    this.calories = '285 kcal',
    this.servings = '2 servings',
    this.healthTags = const ['High Protein', 'Low Sugar'],
    this.nutritionData,
  });

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _bgColor = const Color(0xFFFAF9F9);

  int _currentIndex = 0;

  int _parseInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is double) return value.round();

    final match = RegExp(r'\d+').firstMatch(value?.toString() ?? '');

    return match != null
        ? (int.tryParse(match.group(0)!) ?? fallback)
        : fallback;
  }

  @override
  Widget build(BuildContext context) {
    final int kcal = _parseInt(widget.calories, 285);

    final int protein = _parseInt(
      widget.nutritionData?['protein'],
      (kcal * 0.30 / 4).round(),
    );

    final int carbs = _parseInt(
      widget.nutritionData?['carbs'],
      (kcal * 0.38 / 4).round(),
    );

    final int fat = _parseInt(
      widget.nutritionData?['fat'],
      (kcal * 0.32 / 9).round(),
    );

    final int macroCalTotal =
    (protein * 4 + carbs * 4 + fat * 9).clamp(1, 99999);

    final double proteinPct = (protein * 4) / macroCalTotal;
    final double carbsPct = (carbs * 4) / macroCalTotal;
    final double fatPct = (fat * 9) / macroCalTotal;

    final String fibre =
        widget.nutritionData?['fibre']?.toString() ??
            '${(carbs * 0.15).round().clamp(1, 20)} g';

    final String sugar =
        widget.nutritionData?['sugar']?.toString() ??
            '${(carbs * 0.2).round().clamp(1, 25)} g';

    final String satFat =
        widget.nutritionData?['saturatedFat']?.toString() ??
            '${(fat * 0.25).round().clamp(1, 20)} g';

    final String sodium =
        widget.nutritionData?['sodium']?.toString() ?? '180 mg';

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nutrition at a glance',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.more_horiz,
              color: Colors.white,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipe Header Card
            Container(
              padding: const EdgeInsets.all(16),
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
                    child: widget.imageUrl.isNotEmpty
                        ? Image.network(
                      widget.imageUrl,
                      height: 56,
                      width: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _thumbFallback(),
                    )
                        : _thumbFallback(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Per serving · ${widget.servings}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Macros Card
            Container(
              padding: const EdgeInsets.all(20),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$kcal',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                              height: 1,
                            ),
                          ),
                          Text(
                            'kcal per serving',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _primaryColor,
                            width: 4,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '${(proteinPct * 100).round()}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Macro balance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildMacroRow(
                    'Protein',
                    '$protein g',
                    proteinPct,
                    _primaryColor,
                  ),
                  const SizedBox(height: 12),
                  _buildMacroRow(
                    'Carbs',
                    '$carbs g',
                    carbsPct,
                    const Color(0xFFD4A373),
                  ),
                  const SizedBox(height: 12),
                  _buildMacroRow(
                    'Fat',
                    '$fat g',
                    fatPct,
                    const Color(0xFFE9C46A),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Energy share · ${(proteinPct * 100).round()}% protein, '
                        '${(carbsPct * 100).round()}% carbs, '
                        '${(fatPct * 100).round()}% fat',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Nutrition Breakdown Card
            Container(
              padding: const EdgeInsets.all(20),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nutrition breakdown',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildNutritionRow('Fibre', fibre),
                  const SizedBox(height: 12),
                  _buildNutritionRow('Total sugar', sugar),
                  const SizedBox(height: 12),
                  _buildNutritionRow('Saturated fat', satFat),
                  const SizedBox(height: 12),
                  _buildNutritionRow('Sodium', sodium),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (widget.healthTags.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.healthTags.map(_buildGreenChip).toList(),
              ),
              const SizedBox(height: 16),
            ],

            Text(
              'One serving = half the recipe, without rice or ruti.\n'
                  'Nutrition values are estimated per serving and do not replace medical advice.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),

      // Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 0) {
            Navigator.popUntil(context, (route) => route.isFirst);
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const ExplorePage(),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const GroceryPage(),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const SavedPage(),
              ),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilePage(),
              ),
            );
          }

          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: _primaryColor,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_basket_outlined),
            activeIcon: Icon(Icons.shopping_basket),
            label: 'Grocery',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            activeIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _thumbFallback() {
    return Container(
      height: 56,
      width: 56,
      color: const Color(0xFFF3EAEB),
      child: Icon(
        Icons.restaurant,
        color: _primaryColor,
      ),
    );
  }

  // Macro Progress Row
  Widget _buildMacroRow(
      String label,
      String amount,
      double progress,
      Color color,
      ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
            Text(
              amount,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: Colors.grey.shade100,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  // Nutrition Row
  Widget _buildNutritionRow(String label, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  // Green Chip
  Widget _buildGreenChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF2E7D32),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
