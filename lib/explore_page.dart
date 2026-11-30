import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'recipe_detail_page.dart';
import 'grocery_page.dart';
import 'saved_page.dart';
import 'profile_page.dart';

class ExplorePage extends StatefulWidget {
  final String? initialDistrict;
  final String? initialQuery;

  const ExplorePage({
    super.key,
    this.initialDistrict,
    this.initialQuery,
  });

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final int _currentIndex = 1;

  late final TextEditingController _searchController;
  String _searchQuery = '';
  String _selectedDistrict = 'All districts';
  bool _onlyUnder30Min = false;
  String _selectedHealthTag = 'All tags';

  final List<String> _districts = const [
    'All districts',
    'Dhaka',
    'Sylhet',
    'Chattogram',
    'Khulna',
    'Rajshahi',
    'Barishal',
    'Rangpur',
  ];

  final List<String> _healthTags = const [
    'All tags',
    'High Protein',
    'Diabetic Friendly',
    'Low Sugar',
    'Quick Meal',
    'Low Carb',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDistrict != null && widget.initialDistrict!.isNotEmpty) {
      _selectedDistrict = widget.initialDistrict!;
    }
    _searchQuery = widget.initialQuery?.trim() ?? '';
    _searchController = TextEditingController(text: _searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int? _extractMinutes(String timeStr) {
    final match = RegExp(r'\d+').firstMatch(timeStr);
    return match != null ? int.tryParse(match.group(0)!) : null;
  }

  List<QueryDocumentSnapshot> _filterRecipes(List<QueryDocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status']?.toString().toLowerCase();
      if (status != null && status.isNotEmpty && status != 'approved') {
        return false;
      }

      final title = data['title']?.toString() ?? '';
      final region =
          data['tag']?.toString() ?? data['region']?.toString() ?? '';
      final time = data['time']?.toString() ?? '';
      final List<String> tags = [
        if (data['healthTags'] is List)
          ...List<String>.from(data['healthTags']),
        if (data['tags'] is List) ...List<String>.from(data['tags']),
      ];

      if (_selectedDistrict != 'All districts' &&
          region.toLowerCase() != _selectedDistrict.toLowerCase()) {
        return false;
      }

      if (_onlyUnder30Min) {
        final mins = _extractMinutes(time);
        if (mins == null || mins > 30) return false;
      }

      if (_selectedHealthTag != 'All tags') {
        final hasTag = tags.any(
              (t) => t.toLowerCase() == _selectedHealthTag.toLowerCase(),
            ) ||
            title.toLowerCase().contains(_selectedHealthTag.toLowerCase());
        if (!hasTag) return false;
      }

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final ingredientsText = data['ingredients'] is List
            ? (data['ingredients'] as List).join(' ').toLowerCase()
            : '';
        final searchable =
            '$title $region ${tags.join(' ')} $ingredientsText'.toLowerCase();
        if (!searchable.contains(q)) return false;
      }

      return true;
    }).toList();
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
        const SnackBar(content: Text('Please log in to save recipes.')),
      );
      return;
    }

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
          const SnackBar(content: Text('Removed from saved recipes')),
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
  }

  void _showOptionPicker({
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: options.map((opt) {
                  final isCurrent = opt == selected;
                  return ListTile(
                    title: Text(
                      opt,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCurrent ? _primaryColor : Colors.black87,
                      ),
                    ),
                    trailing: isCurrent
                        ? Icon(Icons.check, color: _primaryColor)
                        : null,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      onSelected(opt);
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: _primaryColor,
            padding: const EdgeInsets.only(
              top: 50,
              bottom: 20,
              left: 20,
              right: 20,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Find your next meal',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (_selectedDistrict != 'All districts' ||
                    _onlyUnder30Min ||
                    _selectedHealthTag != 'All tags' ||
                    _searchQuery.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedDistrict = 'All districts';
                        _onlyUnder30Min = false;
                        _selectedHealthTag = 'All tags';
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(color: Colors.white),
                    ),
                  )
                else
                  const Icon(Icons.explore, color: Colors.white70),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('recipes')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  );
                }

                final allDocs = snapshot.data?.docs ?? [];
                final filteredDocs = _filterRecipes(allDocs);

                return StreamBuilder<QuerySnapshot>(
                  stream: user == null
                      ? null
                      : FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('saved_recipes')
                          .snapshots(),
                  builder: (context, savedSnap) {
                    final Set<String> savedIds = savedSnap.data?.docs
                            .map((d) => d.id)
                            .toSet() ??
                        {};

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Search recipes',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _searchController,
                                onChanged: (value) {
                                  setState(() => _searchQuery = value.trim());
                                },
                                decoration: InputDecoration(
                                  hintText: 'e.g. Chicken, Beef, Sylhet...',
                                  hintStyle: TextStyle(
                                    color: Colors.grey.shade400,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search,
                                    color: _primaryColor,
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        )
                                      : null,
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () => _showOptionPicker(
                                        title: 'Select District',
                                        options: _districts,
                                        selected: _selectedDistrict,
                                        onSelected: (val) => setState(
                                          () => _selectedDistrict = val,
                                        ),
                                      ),
                                      child: _buildFilterChip(
                                        '$_selectedDistrict ∨',
                                        _selectedDistrict == 'All districts'
                                            ? const Color(0xFFF9EBEC)
                                            : _primaryColor,
                                        _selectedDistrict == 'All districts'
                                            ? _primaryColor
                                            : Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _onlyUnder30Min =
                                            !_onlyUnder30Min,
                                      ),
                                      child: _buildFilterChip(
                                        '≤ 30 min',
                                        _onlyUnder30Min
                                            ? _primaryColor
                                            : const Color(0xFFF9EBEC),
                                        _onlyUnder30Min
                                            ? Colors.white
                                            : _primaryColor,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => _showOptionPicker(
                                        title: 'Select Diet / Health Tag',
                                        options: _healthTags,
                                        selected: _selectedHealthTag,
                                        onSelected: (val) => setState(
                                          () => _selectedHealthTag = val,
                                        ),
                                      ),
                                      child: _buildFilterChip(
                                        '$_selectedHealthTag ∨',
                                        _selectedHealthTag == 'All tags'
                                            ? const Color(0xFFE8F5E9)
                                            : const Color(0xFF2E7D32),
                                        _selectedHealthTag == 'All tags'
                                            ? const Color(0xFF2E7D32)
                                            : Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${filteredDocs.length} recipes found',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'Live from SmartBite',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: filteredDocs.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24.0),
                                    child: Text(
                                      _searchQuery.isEmpty
                                          ? 'No matching recipes found.'
                                          : 'No recipes found for "$_searchQuery"',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  itemCount: filteredDocs.length,
                                  itemBuilder: (context, index) {
                                    final doc = filteredDocs[index];
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final title =
                                        data['title']?.toString() ?? 'Recipe';
                                    final tag = data['tag']?.toString() ??
                                        data['region']?.toString() ??
                                        'Bangladesh';
                                    final time =
                                        data['time']?.toString() ?? '30 min';
                                    final calories =
                                        data['calories']?.toString() ??
                                            '280 kcal';
                                    final imageUrl =
                                        data['imageUrl']?.toString() ??
                                            data['image']?.toString() ??
                                            '';
                                    final isSaved = savedIds.contains(doc.id);

                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 16.0),
                                      child: _buildRecipeCard(
                                        docId: doc.id,
                                        data: data,
                                        title: title,
                                        tag: tag,
                                        time: time,
                                        calories: calories,
                                        imageUrl: imageUrl,
                                        isSaved: isSaved,
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 0) {
            Navigator.popUntil(context, (route) => route.isFirst);
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const GroceryPage()),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const SavedPage()),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const ProfilePage()),
            );
          }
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

  Widget _buildFilterChip(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRecipeCard({
    required String docId,
    required Map<String, dynamic> data,
    required String title,
    required String tag,
    required String time,
    required String calories,
    required String imageUrl,
    required bool isSaved,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RecipeDetailPage(
              recipeId: docId,
              recipeData: data,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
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
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imageFallback(),
                    )
                  : _imageFallback(),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9EBEC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: _primaryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _toggleSaveRecipe(
                          recipeId: docId,
                          title: title,
                          time: time,
                          region: tag,
                          imageUrl: imageUrl,
                        ),
                        child: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_border,
                          color: _primaryColor,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$time  •  $calories',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      height: 140,
      width: double.infinity,
      color: const Color(0xFFF3EAEB),
      child: Icon(Icons.restaurant, size: 40, color: _primaryColor),
    );
  }
}
