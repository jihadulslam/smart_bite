
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_page.dart';
import 'login_page.dart';

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key});

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _chipInactiveBg = const Color(0xFFF9EBEC);
  final Color _greenText = const Color(0xFF2E7D32);
  final Color _greenBg = const Color(0xFFE8F5E9);

  final Set<String> _selectedFoodPrefs = {
    'Fish & chicken',
    'Local flavours',
    'Quick meals',
  };

  final Set<String> _selectedHealthConds = {'Diabetes'};

  final Set<String> _selectedDietTags = {
    'Diabetic Friendly',
    'Low Sugar',
  };

  final Set<String> _selectedRoutines = {
    'Early start',
    'Cook in 30 min',
  };

  String _selectedProfession = 'School teacher';

  final List<String> _professions = [
    'School teacher',
    'Doctor',
    'Engineer',
    'Student',
    'Homemaker',
    'Business',
    'Other',
  ];

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null && mounted) {
        if (data['foodPreferences'] is List) {
          _selectedFoodPrefs
            ..clear()
            ..addAll(List<String>.from(data['foodPreferences']));
        }

        if (data['healthConditions'] is List) {
          _selectedHealthConds
            ..clear()
            ..addAll(List<String>.from(data['healthConditions']));
        }

        if (data['dietTags'] is List) {
          _selectedDietTags
            ..clear()
            ..addAll(List<String>.from(data['dietTags']));
        }

        if (data['dailyRoutines'] is List) {
          _selectedRoutines
            ..clear()
            ..addAll(List<String>.from(data['dailyRoutines']));
        }

        final savedProf = data['profession']?.toString();

        if (savedProf != null && _professions.contains(savedProf)) {
          _selectedProfession = savedProf;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load preferences: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _savePreferences() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to save preferences.'),
          backgroundColor: Colors.orange,
        ),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final List<String> displayHealthTags = {
        ..._selectedDietTags,
        ..._selectedHealthConds.where((c) => c != 'None'),
      }.toList();

      final List<String> summaryParts = [
        ..._selectedFoodPrefs,
        ..._selectedRoutines,
      ];

      final String mealNote = summaryParts.isEmpty
          ? 'Quick meals for your busy weekdays.'
          : summaryParts.take(3).join(' · ');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'foodPreferences': _selectedFoodPrefs.toList(),
        'healthConditions': _selectedHealthConds.toList(),
        'dietTags': _selectedDietTags.toList(),
        'dailyRoutines': _selectedRoutines.toList(),
        'profession': _selectedProfession,
        'displayHealthTags': displayHealthTags,
        'mealNote': mealNote,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kitchen preferences saved!'),
            backgroundColor: Colors.green,
          ),
        );

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const HomePage(),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save preferences: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F9),
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        title: const Text(
          'Made for you',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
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
      body: _isLoading
          ? Center(
        child: CircularProgressIndicator(
          color: _primaryColor,
        ),
      )
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR KITCHEN • STEP 2 OF 2',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 4,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _primaryColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Good food, your way.',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell us what fits your taste and everyday life.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Food preferences',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildChip('Fish & chicken', _selectedFoodPrefs),
                  _buildChip('Vegetarian', _selectedFoodPrefs),
                  _buildChip('Mild spice', _selectedFoodPrefs),
                  _buildChip('Local flavours', _selectedFoodPrefs),
                  _buildChip('Quick meals', _selectedFoodPrefs),
                ],
              ),

              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Health conditions • optional',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildChip('Diabetes', _selectedHealthConds),
                        _buildChip('Hypertension', _selectedHealthConds),
                        _buildChip('None', _selectedHealthConds),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildGreenChip(
                          'Diabetic Friendly',
                          _selectedDietTags,
                        ),
                        _buildGreenChip(
                          'Low Sugar',
                          _selectedDietTags,
                        ),
                        _buildGreenChip(
                          'High Protein',
                          _selectedDietTags,
                        ),
                        _buildGreenChip(
                          'Low Carb',
                          _selectedDietTags,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Preferences guide recipe suggestions, not medical advice. You can skip or change these anytime.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Profession',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedProfession,
                icon: const Icon(Icons.keyboard_arrow_down),
                decoration: InputDecoration(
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
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: _professions.map((profession) {
                  return DropdownMenuItem<String>(
                    value: profession,
                    child: Text(
                      profession,
                      style: const TextStyle(
                        color: Colors.black87,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedProfession = newValue;
                    });
                  }
                },
              ),

              const SizedBox(height: 24),

              const Text(
                'Daily routine',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildChip('Early start', _selectedRoutines),
                  _buildChip('Desk-based', _selectedRoutines),
                  _buildChip('Active day', _selectedRoutines),
                  _buildChip('Cook in 30 min', _selectedRoutines),
                  _buildChip('Weekend prep', _selectedRoutines),
                ],
              ),

              const SizedBox(height: 16),
              Text(
                'Only you can see your health preferences.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF9F9),
          border: Border(
            top: BorderSide(
              color: Colors.grey.shade200,
            ),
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
              onPressed: (_isLoading || _isSaving)
                  ? null
                  : _savePreferences,
              child: _isSaving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
                  : const Text(
                'Personalize my kitchen',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(String label, Set<String> selectedSet) {
    final isSelected = selectedSet.contains(label);

    return GestureDetector(
      onTap: () {
        setState(() {
          if (selectedSet == _selectedHealthConds) {
            if (label == 'None') {
              if (isSelected) {
                selectedSet.remove('None');
              } else {
                selectedSet
                  ..clear()
                  ..add('None');
              }
            } else {
              selectedSet.remove('None');

              if (isSelected) {
                selectedSet.remove(label);
              } else {
                selectedSet.add(label);
              }
            }
          } else {
            if (isSelected) {
              selectedSet.remove(label);
            } else {
              selectedSet.add(label);
            }
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? _primaryColor : _chipInactiveBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : _primaryColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildGreenChip(String label, Set<String> selectedSet) {
    final isSelected = selectedSet.contains(label);

    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            selectedSet.remove(label);
          } else {
            selectedSet.add(label);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? _greenBg : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? _greenText : Colors.grey.shade600,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

