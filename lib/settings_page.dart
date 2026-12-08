
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'welcome_page.dart';
import 'edit_profile_page.dart';
import 'help_support_page.dart';
import 'explore_page.dart';
import 'grocery_page.dart';
import 'saved_page.dart';
import 'profile_page.dart';
import 'app_language.dart';
import 'notification_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _bgColor = const Color(0xFFFAF9F9);

  final int _currentIndex = 4;

  bool mealReminders = true;
  bool foodStories = false;
  bool offersPromotions = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null && mounted) {
        setState(() {
          mealReminders = data['notificationsEnabled'] ?? true;
          foodStories = data['foodStoriesEnabled'] ?? false;
          offersPromotions = data['offersPromotionsEnabled'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('Settings loading error: $e');
    }
  }

  Future<void> _updateUserSetting(String field, dynamic value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({
      field: value,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _showLanguagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Language',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final lang in ['English', 'বাংলা'])
              ListTile(
                title: Text(lang),
                trailing: AppLang.current.value == lang
                    ? Icon(
                  Icons.check_circle,
                  color: _primaryColor,
                )
                    : null,
                onTap: () async {
                  AppLang.setLanguage(lang);
                  Navigator.pop(sheetContext);

                  if (mounted) {
                    setState(() {});
                  }

                  try {
                    await _updateUserSetting('language', lang);
                  } catch (e) {
                    debugPrint('Language save error: $e');
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeMealReminders(bool value) async {
    setState(() {
      mealReminders = value;
    });

    try {
      if (value) {
        await NotificationService.requestPermission();
        await NotificationService.scheduleDailyReminder();
      } else {
        await NotificationService.cancelAll();
      }

      await _updateUserSetting('notificationsEnabled', value);
    } catch (e) {
      debugPrint('Meal reminder update error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update meal reminders: $e'),
        ),
      );
    }
  }

  Future<void> _changeFoodStories(bool value) async {
    setState(() {
      foodStories = value;
    });

    try {
      await _updateUserSetting('foodStoriesEnabled', value);
    } catch (e) {
      debugPrint('Food stories update error: $e');
    }
  }

  Future<void> _changeOffersPromotions(bool value) async {
    setState(() {
      offersPromotions = value;
    });

    try {
      await _updateUserSetting('offersPromotionsEnabled', value);
    } catch (e) {
      debugPrint('Offers update error: $e');
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const WelcomePage(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Settings',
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
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('ACCOUNT & PREFERENCES'),

            _buildListTile(
              Icons.person_outline,
              'Account details',
              '',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EditProfilePage(),
                  ),
                );
              },
            ),

            _buildListTile(
              Icons.shield_outlined,
              'Privacy & your data',
              '',
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Privacy & your data'),
                    content: const Text(
                      'Your health preferences, saved recipes, meal plans, '
                          'and grocery lists are stored privately under your '
                          'SmartBite account.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),

            _buildListTile(
              Icons.translate,
              'Language',
              AppLang.current.value,
              onTap: _showLanguagePicker,
            ),

            const SizedBox(height: 16),

            _buildSectionHeader('NOTIFICATIONS'),

            _buildSwitchTile(
              Icons.access_time,
              'Meal reminders',
              mealReminders,
              _changeMealReminders,
            ),

            _buildSwitchTile(
              Icons.article_outlined,
              'Food stories',
              foodStories,
              _changeFoodStories,
            ),

            _buildSwitchTile(
              Icons.local_offer_outlined,
              'Offers & promotions',
              offersPromotions,
              _changeOffersPromotions,
            ),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              child: Text(
                'Reminders at 8 AM, 1 PM and 7:30 PM.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ),

            const SizedBox(height: 16),

            _buildListTile(
              Icons.help_outline,
              'Help & support',
              '',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HelpSupportPage(),
                  ),
                );
              },
            ),

            _buildListTile(
              Icons.info_outline,
              'About SmartBite',
              'v1.0',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'SmartBite',
                  applicationVersion: 'v1.0.0',
                  applicationLegalese:
                  'Your smart Bangladeshi kitchen companion.',
                );
              },
            ),

            const SizedBox(height: 32),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.grey.shade300,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: Colors.white,
                  ),
                  onPressed: _logout,
                  child: Text(
                    'Log out',
                    style: TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Your kitchen preferences stay private.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 8,
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          color: _primaryColor,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildListTile(
      IconData icon,
      String title,
      String trailingText, {
        required VoidCallback onTap,
      }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: _primaryColor),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          color: Colors.black87,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText.isNotEmpty)
            Text(
              trailingText,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
              ),
            ),
          const SizedBox(width: 8),
          Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: _primaryColor,
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile(
      IconData icon,
      String title,
      bool value,
      ValueChanged<bool> onChanged,
      ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: _primaryColor),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          color: Colors.black87,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: _primaryColor,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: Colors.grey.shade300,
      ),
    );
  }
}
