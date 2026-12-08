
import 'dart:async';
import 'package:flutter/material.dart';
import 'home_page.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final PageController _pageController = PageController();
  final ValueNotifier<int> _currentPage = ValueNotifier<int>(0);

  Timer? _timer;

  final List<Map<String, String>> _slides = [
    {
      'image':
      'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=1200',
      'badge': 'EAT HEALTHY',
      'title': 'Healthy Food,\nHealthy Life',
      'description':
      'Discover delicious and healthy recipes for your everyday life.',
    },
    {
      'image':
      'https://images.unsplash.com/photo-1547592180-85f173990554?w=1200',
      'badge': 'SMART NUTRITION',
      'title': 'Nutrition Made\nSimple',
      'description':
      'Get personalized meal plans based on your health and lifestyle.',
    },
    {
      'image':
      'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1200',
      'badge': 'YOUR HEALTH',
      'title': 'Start Your\nHealthy Journey',
      'description':
      'Make better food choices and build healthy habits every day.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted || !_pageController.hasClients) return;

      final int nextPage =
          (_currentPage.value + 1) % _slides.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _currentPage.dispose();
    super.dispose();
  }

  void _goToHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const HomePage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F9),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  _currentPage.value = index;
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return _buildSlide(slide);
                },
              ),
            ),

            const SizedBox(height: 20),

            ValueListenableBuilder<int>(
              valueListenable: _currentPage,
              builder: (context, currentIndex, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                        (index) => GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          index,
                          duration:
                          const Duration(milliseconds: 400),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: _buildDot(index == currentIndex),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _goToHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(0xFF7A232E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Get Started',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide(Map<String, String> slide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),

          Expanded(
            flex: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(
                slide['image']!,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFFEFE8E8),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.restaurant,
                      size: 70,
                      color: Color(0xFF7A232E),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 28),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E6E8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              slide['badge']!,
              style: const TextStyle(
                color: Color(0xFF7A232E),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            slide['title']!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Color(0xFF292323),
              height: 1.2,
            ),
          ),

          const SizedBox(height: 14),

          Text(
            slide['description']!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black54,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: isActive ? 25 : 8,
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF7A232E)
            : const Color(0xFFD8C8CA),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}
