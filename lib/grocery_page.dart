import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'explore_page.dart';
import 'saved_page.dart';
import 'profile_page.dart';
import 'login_page.dart';

class GroceryPage extends StatefulWidget {
  const GroceryPage({super.key});

  @override
  State<GroceryPage> createState() => _GroceryPageState();
}

class _GroceryPageState extends State<GroceryPage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _cardBgColor = const Color(0xFFF9EBEC);
  final int _currentIndex = 2;

  final List<Map<String, dynamic>> _guestIngredients = [];

  Future<void> _showAddItemDialog(User? user) async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add grocery item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Item name',
                hintText: 'e.g. Mustard oil',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              decoration: const InputDecoration(
                labelText: 'Amount (optional)',
                hintText: 'e.g. 500 ml',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(dialogContext, {
                'name': name,
                'amount': amountController.text.trim(),
              });
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result == null) return;

    if (user == null) {
      setState(() {
        _guestIngredients.add({
          'name': result['name']!,
          'amount': result['amount']!,
          'isChecked': false,
          'recipeTitle': 'Custom item',
        });
      });
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('grocery_items')
        .add({
      'name': result['name'],
      'amount': result['amount'],
      'isChecked': false,
      'recipeTitle': 'Custom item',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _clearItems(User? user, {required bool onlyChecked}) async {
    if (user == null) {
      setState(() {
        if (onlyChecked) {
          _guestIngredients.removeWhere((item) => item['isChecked'] == true);
        } else {
          _guestIngredients.clear();
        }
      });
      return;
    }

    final col = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('grocery_items');
    final snap = onlyChecked
        ? await col.where('isChecked', isEqualTo: true).get()
        : await col.get();

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F9),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: _primaryColor,
            padding: const EdgeInsets.only(
              top: 50,
              bottom: 20,
              left: 20,
              right: 12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grocery list',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz, color: Colors.white),
                  onSelected: (value) {
                    if (value == 'clear_checked') {
                      _clearItems(user, onlyChecked: true);
                    } else if (value == 'clear_all') {
                      _clearItems(user, onlyChecked: false);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'clear_checked',
                      child: Text('Clear checked items'),
                    ),
                    PopupMenuItem(
                      value: 'clear_all',
                      child: Text('Clear all items'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: user == null
                ? _buildGroceryBody(
                    user: null,
                    items: _guestIngredients,
                    docIds: const [],
                  )
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('grocery_items')
                        .orderBy('createdAt', descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(color: _primaryColor),
                        );
                      }

                      final docs = snapshot.data?.docs ?? [];
                      final items = docs
                          .map((d) => d.data() as Map<String, dynamic>)
                          .toList();
                      final docIds = docs.map((d) => d.id).toList();

                      return _buildGroceryBody(
                        user: user,
                        items: items,
                        docIds: docIds,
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
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const ExplorePage()),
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

  Widget _buildGroceryBody({
    required User? user,
    required List<Map<String, dynamic>> items,
    required List<String> docIds,
  }) {
    final int totalItems = items.length;
    final int checkedItems =
        items.where((item) => item['isChecked'] == true).length;
    final int remainingItems = totalItems - checkedItems;
    final double progress = totalItems == 0 ? 0 : checkedItems / totalItems;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user == null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: _primaryColor),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Log in to sync your grocery list across recipes and meal plans.',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                    },
                    child: Text(
                      'Log in',
                      style: TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardBgColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      totalItems == 0
                          ? 'Your basket is empty'
                          : 'Your basket is coming along',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      '$checkedItems / $totalItems',
                      style: TextStyle(
                        fontSize: 14,
                        color: _primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  totalItems == 0
                      ? 'Add items manually or from any recipe'
                      : '$remainingItems ingredients left to pick up',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_basket_outlined,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No grocery items yet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap "Add an item" below or add ingredients from a recipe.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final bool isChecked = item['isChecked'] == true;
                  final String name = item['name']?.toString() ?? '';
                  final String amount = item['amount']?.toString() ?? '';
                  final String recipeTitle =
                      item['recipeTitle']?.toString() ?? '';
                  final bool isLast = index == items.length - 1;

                  return Column(
                    children: [
                      CheckboxListTile(
                        value: isChecked,
                        onChanged: (bool? value) async {
                          final nextVal = value ?? false;
                          if (user == null) {
                            setState(() {
                              _guestIngredients[index]['isChecked'] = nextVal;
                            });
                          } else {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('grocery_items')
                                .doc(docIds[index])
                                .update({'isChecked': nextVal});
                          }
                        },
                        activeColor: _primaryColor,
                        checkColor: Colors.white,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.only(
                          left: 12,
                          right: 8,
                          top: 2,
                          bottom: 2,
                        ),
                        checkboxShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        secondary: IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.grey.shade400,
                            size: 20,
                          ),
                          onPressed: () async {
                            if (user == null) {
                              setState(() {
                                _guestIngredients.removeAt(index);
                              });
                            } else {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user.uid)
                                  .collection('grocery_items')
                                  .doc(docIds[index])
                                  .delete();
                            }
                          },
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: isChecked
                                      ? Colors.grey.shade500
                                      : Colors.black87,
                                  decoration: isChecked
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            if (amount.isNotEmpty)
                              Text(
                                amount,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isChecked
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade700,
                                  decoration: isChecked
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                          ],
                        ),
                        subtitle: recipeTitle.isNotEmpty
                            ? Text(
                                recipeTitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                              )
                            : null,
                      ),
                      if (!isLast)
                        Divider(
                          color: Colors.grey.shade100,
                          height: 1,
                          indent: 56,
                          endIndent: 16,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                backgroundColor: Colors.white,
              ),
              onPressed: () => _showAddItemDialog(user),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: _primaryColor, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Add an item',
                    style: TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
