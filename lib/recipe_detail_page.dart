
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'cooking_mode_page.dart';
import 'nutrition_page.dart';
import 'grocery_page.dart';

class RecipeDetailPage extends StatefulWidget {
  final String? recipeId;
  final Map<String, dynamic>? recipeData;

  const RecipeDetailPage({
    super.key,
    this.recipeId,
    this.recipeData,
  });

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  final Color _primaryColor = const Color(0xFF7A232E);

  Map<String, dynamic>? _loadedData;
  bool _isLoadingRecipe = false;
  bool _isAddingGrocery = false;

  static const Map<String, dynamic> _fallbackRecipe = {
    'title': 'Sylheti lemon chicken',
    'description': 'A lighter take on a zesty Sylheti favourite.',
    'tag': 'Sylhet',
    'time': '30 min',
    'calories': '285 kcal',
    'servings': '2 servings',
    'imageUrl':
    'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=800',
    'healthTags': [
      'Diabetic Friendly',
      'High Protein',
      'Low Sugar',
    ],
    'ingredients': [
      {'name': 'Chicken breast', 'amount': '300 g'},
      {'name': 'Lemon', 'amount': '1 medium'},
      {'name': 'Onion', 'amount': '1 medium'},
      {'name': 'Plain yogurt', 'amount': '60 g'},
      {'name': 'Ginger-garlic paste', 'amount': '1 tbsp'},
      {'name': 'Turmeric', 'amount': '½ tsp'},
      {'name': 'Mustard oil', 'amount': '2 tsp'},
    ],
    'steps': [
      'Wash and pat dry the chicken pieces, then score lightly for seasoning.',
      'Coat the chicken with yogurt, lemon juice, ginger-garlic paste and turmeric. Rest for 10 minutes while you slice the onion.',
      'Heat mustard oil in a pan and soften the sliced onion over medium heat for 4 minutes.',
      'Add the marinated chicken and sear on medium-high heat for 8 minutes until lightly browned.',
      'Cover and simmer on low heat for 10 minutes until cooked through, then serve warm with fresh lemon.',
    ],
  };

  @override
  void initState() {
    super.initState();

    _loadedData = widget.recipeData;

    if ((_loadedData == null ||
        !_loadedData!.containsKey('ingredients')) &&
        widget.recipeId != null &&
        widget.recipeId!.isNotEmpty) {
      _fetchRecipeById(widget.recipeId!);
    }
  }

  Future<void> _fetchRecipeById(String id) async {
    if (mounted) {
      setState(() => _isLoadingRecipe = true);
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('recipes')
          .doc(id)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _loadedData = {
            ...(_loadedData ?? {}),
            ...(doc.data() ?? {}),
          };
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to load recipe: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingRecipe = false);
      }
    }
  }

  Map<String, dynamic> get _effectiveData =>
      _loadedData ?? _fallbackRecipe;

  String get _effectiveRecipeId {
    if (widget.recipeId != null && widget.recipeId!.isNotEmpty) {
      return widget.recipeId!;
    }

    final title =
        _effectiveData['title']?.toString() ?? 'recipe';

    return title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  }

  List<Map<String, String>> _parseIngredients(dynamic raw) {
    if (raw is! List || raw.isEmpty) {
      return List<Map<String, String>>.from(
        (_fallbackRecipe['ingredients'] as List).map(
              (e) => Map<String, String>.from(e as Map),
        ),
      );
    }

    return raw.map<Map<String, String>>((item) {
      if (item is Map) {
        return {
          'name': item['name']?.toString() ?? '',
          'amount': item['amount']?.toString() ?? '',
        };
      }

      final str = item.toString().trim();

      for (final sep in [' - ', ' – ', ': ', '·']) {
        if (str.contains(sep)) {
          final parts = str.split(sep);

          return {
            'name': parts.first.trim(),
            'amount': parts.sublist(1).join(sep).trim(),
          };
        }
      }

      return {
        'name': str,
        'amount': '',
      };
    }).where((e) => e['name']!.isNotEmpty).toList();
  }

  List<String> _parseSteps(dynamic raw) {
    if (raw is List && raw.isNotEmpty) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return List<String>.from(
      _fallbackRecipe['steps'] as List,
    );
  }

  List<String> _parseTags(Map<String, dynamic> data) {
    final List<String> result = [];

    if (data['healthTags'] is List) {
      result.addAll(
        List<String>.from(data['healthTags']),
      );
    }

    if (data['tags'] is List) {
      for (final tag in List<String>.from(data['tags'])) {
        if (!result.contains(tag)) {
          result.add(tag);
        }
      }
    }

    return result;
  }

  Future<void> _toggleSaveRecipe({
    required String recipeId,
    required String title,
    required String time,
    required String region,
    required String imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to save recipes.'),
        ),
      );
      return;
    }

    try {
      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('saved_recipes')
          .doc(recipeId);

      final doc = await docRef.get();

      if (doc.exists) {
        await docRef.delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from saved recipes'),
            ),
          );
        }
      } else {
        await docRef.set({
          'recipeId': recipeId,
          'title': title,
          'time': time,
          'region': region,
          'imageUrl': imageUrl,
          'savedAt': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Recipe saved!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to save recipe: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _addToGroceryList(
      String recipeTitle,
      List<Map<String, String>> ingredients,
      ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please log in to add items to your grocery list.',
          ),
        ),
      );
      return;
    }

    setState(() => _isAddingGrocery = true);

    try {
      final batch = FirebaseFirestore.instance.batch();

      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('grocery_items');

      for (final ing in ingredients) {
        final docId = '${_effectiveRecipeId}_${ing['name']}'
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_');

        batch.set(
          col.doc(docId),
          {
            'name': ing['name'],
            'amount': ing['amount'] ?? '',
            'isChecked': false,
            'recipeTitle': recipeTitle,
            'recipeId': _effectiveRecipeId,
            'createdAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added ${ingredients.length} ingredients to Grocery List!',
            ),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GroceryPage(),
                  ),
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update grocery list: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAddingGrocery = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _effectiveData;

    final String title =
        data['title']?.toString() ?? 'Untitled Recipe';

    final String description =
        data['description']?.toString() ??
            'A flavorful Bangladeshi home-style recipe tailored for your kitchen.';

    final String region =
        data['tag']?.toString() ??
            data['region']?.toString() ??
            'Bangladesh';

    final String time = data['time']?.toString() ?? '30 min';
    final String calories = data['calories']?.toString() ?? '285 kcal';
    final String servings = data['servings']?.toString() ?? '2 servings';

    final String imageUrl =
        data['imageUrl']?.toString() ??
            data['image']?.toString() ??
            '';

    final List<String> tags = _parseTags(data);
    final List<Map<String, String>> ingredients =
    _parseIngredients(data['ingredients']);
    final List<String> steps = _parseSteps(data['steps']);

    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primaryColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CookingModePage(
                title: title,
                imageUrl: imageUrl,
                time: time,
                servings: servings,
                steps: steps,
                ingredients: ingredients.map((i) {
                  return i['amount']!.isEmpty
                      ? i['name']!
                      : '${i['name']} · ${i['amount']}';
                }).toList(),
              ),
            ),
          );
        },
        icon: const Icon(
          Icons.restaurant_menu,
          color: Colors.white,
        ),
        label: const Text(
          'Start Cooking',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoadingRecipe
          ? Center(
        child: CircularProgressIndicator(
          color: _primaryColor,
        ),
      )
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                imageUrl.isNotEmpty
                    ? Image.network(
                  imageUrl,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _heroFallback(),
                )
                    : _heroFallback(),

                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              Navigator.pop(context),
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 20,
                            child: Icon(
                              Icons.arrow_back,
                              color: _primaryColor,
                            ),
                          ),
                        ),

                        if (user == null)
                          GestureDetector(
                            onTap: () => _toggleSaveRecipe(
                              recipeId: _effectiveRecipeId,
                              title: title,
                              time: time,
                              region: region,
                              imageUrl: imageUrl,
                            ),
                            child: CircleAvatar(
                              backgroundColor: Colors.white,
                              radius: 20,
                              child: Icon(
                                Icons.bookmark_border,
                                color: _primaryColor,
                              ),
                            ),
                          )
                        else
                          StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('saved_recipes')
                                .doc(_effectiveRecipeId)
                                .snapshots(),
                            builder: (context, snap) {
                              final bool isSaved =
                                  snap.data?.exists ?? false;

                              return GestureDetector(
                                onTap: () =>
                                    _toggleSaveRecipe(
                                      recipeId: _effectiveRecipeId,
                                      title: title,
                                      time: time,
                                      region: region,
                                      imageUrl: imageUrl,
                                    ),
                                child: CircleAvatar(
                                  backgroundColor:
                                  Colors.white,
                                  radius: 20,
                                  child: Icon(
                                    isSaved
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: _primaryColor,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),

                Positioned(
                  bottom: 16,
                  left: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: 0.9,
                      ),
                      borderRadius:
                      BorderRadius.circular(16),
                    ),
                    child: Text(
                      region,
                      style: TextStyle(
                        color: _primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),

                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                      tags.map(_buildTag).toList(),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMetaInfo(
                        Icons.access_time,
                        time,
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NutritionPage(
                                title: title,
                                imageUrl: imageUrl,
                                calories: calories,
                                servings: servings,
                                healthTags: tags,
                                nutritionData:
                                data['nutrition']
                                is Map<String, dynamic>
                                    ? data['nutrition']
                                as Map<String, dynamic>
                                    : data,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            _buildMetaInfo(
                              Icons.local_fire_department_outlined,
                              calories,
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: _primaryColor,
                            ),
                          ],
                        ),
                      ),

                      _buildMetaInfo(
                        Icons.people_outline,
                        servings,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  Divider(
                    color: Colors.grey.shade200,
                    thickness: 1,
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ingredients',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'For $servings',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  ...ingredients.map(
                        (ingredient) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              ingredient['name']!,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          if (ingredient['amount']!.isNotEmpty)
                            Text(
                              ingredient['amount']!,
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey.shade700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Nutrition is estimated per serving. Tap calories above for full macro breakdown.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: _isAddingGrocery
                ? null
                : () => _addToGroceryList(
              title,
              ingredients,
            ),
            child: _isAddingGrocery
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Row(
              mainAxisAlignment:
              MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_basket_outlined,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'Add to Grocery List',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroFallback() {
    return Container(
      height: 300,
      width: double.infinity,
      color: const Color(0xFFF3EAEB),
      child: Icon(
        Icons.restaurant,
        size: 64,
        color: _primaryColor,
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.green.shade700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMetaInfo(IconData icon, String label) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: _primaryColor,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
