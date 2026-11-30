import 'dart:async';
import 'package:flutter/material.dart';

class CookingModePage extends StatefulWidget {
  final String title;
  final String imageUrl;
  final String time;
  final String servings;
  final List<String> steps;
  final List<String> ingredients;

  const CookingModePage({
    super.key,
    this.title = 'Sylheti lemon chicken',
    this.imageUrl =
        'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=800',
    this.time = '30 min',
    this.servings = '2 servings',
    this.steps = const [
      'Wash and pat dry the chicken pieces, then score lightly for seasoning.',
      'Coat the chicken with yogurt, lemon juice, ginger-garlic paste and turmeric. Rest for 10 minutes while you slice the onion.',
      'Heat mustard oil in a pan and soften the sliced onion over medium heat for 4 minutes.',
      'Add the marinated chicken and sear on medium-high heat for 8 minutes until lightly browned.',
      'Cover and simmer on low heat for 10 minutes until cooked through, then serve warm with fresh lemon.',
    ],
    this.ingredients = const [
      'Chicken · 300 g',
      'Yogurt · 60 g',
      'Turmeric · ½ tsp',
    ],
  });

  @override
  State<CookingModePage> createState() => _CookingModePageState();
}

class _CookingModePageState extends State<CookingModePage> {
  final Color _primaryColor = const Color(0xFF7A232E);
  final Color _bgColor = const Color(0xFFFAF9F9);

  int _currentStepIndex = 0;
  Timer? _timer;
  int _remainingSeconds = 600;
  int _initialStepSeconds = 600;
  bool _isTimerRunning = false;

  List<String> get _steps => widget.steps.isNotEmpty
      ? widget.steps
      : ['Prepare ingredients and cook according to recipe instructions.'];

  @override
  void initState() {
    super.initState();
    _syncTimerWithCurrentStep();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _extractSecondsFromStep(String stepText) {
    final minMatch = RegExp(
      r'(\d+)\s*(?:min|mins|minute|minutes)\b',
      caseSensitive: false,
    ).firstMatch(stepText);
    if (minMatch != null) {
      final mins = int.tryParse(minMatch.group(1)!) ?? 5;
      return (mins.clamp(1, 180)) * 60;
    }
    return 300;
  }

  void _syncTimerWithCurrentStep() {
    _timer?.cancel();
    final secs = _extractSecondsFromStep(_steps[_currentStepIndex]);
    setState(() {
      _initialStepSeconds = secs;
      _remainingSeconds = secs;
      _isTimerRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      setState(() => _isTimerRunning = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _initialStepSeconds;
    }

    setState(() => _isTimerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTimerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Step timer finished!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _remainingSeconds = _initialStepSeconds;
      _isTimerRunning = false;
    });
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _goToStep(int newIndex) {
    if (newIndex < 0 || newIndex >= _steps.length) return;
    setState(() {
      _currentStepIndex = newIndex;
    });
    _syncTimerWithCurrentStep();
  }

  @override
  Widget build(BuildContext context) {
    final int totalSteps = _steps.length;
    final bool isFirstStep = _currentStepIndex == 0;
    final bool isLastStep = _currentStepIndex == totalSteps - 1;
    final String currentStepText = _steps[_currentStepIndex];

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Cooking mode',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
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
              '${widget.time} · ${widget.servings}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 16),

            // Dynamic Step Progress Bars
            Row(
              children: List.generate(totalSteps, (index) {
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: index <= _currentStepIndex
                          ? _primaryColor
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: widget.imageUrl.isNotEmpty
                  ? Image.network(
                      widget.imageUrl,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imageFallback(),
                    )
                  : _imageFallback(),
            ),
            const SizedBox(height: 24),

            Text(
              'STEP ${_currentStepIndex + 1} OF $totalSteps',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),

            Text(
              isLastStep ? 'Final touches' : 'Step ${_currentStepIndex + 1}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              currentStepText,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),
            if (widget.ingredients.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.ingredients
                    .take(5)
                    .map(_buildIngredientChip)
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),

            // Interactive Timer Card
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.timer_outlined, color: _primaryColor, size: 24),
                          const SizedBox(width: 16),
                          Text(
                            _formatDuration(_remainingSeconds),
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: _resetTimer,
                            icon: Icon(Icons.refresh, color: _primaryColor),
                            tooltip: 'Reset timer',
                          ),
                          TextButton.icon(
                            onPressed: _toggleTimer,
                            icon: Icon(
                              _isTimerRunning ? Icons.pause : Icons.play_arrow,
                              color: _primaryColor,
                              size: 20,
                            ),
                            label: Text(
                              _isTimerRunning ? 'Pause' : 'Start',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isTimerRunning
                        ? 'Timer running for step ${_currentStepIndex + 1}'
                        : 'Step timer · tap Start when ready',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              isLastStep
                  ? 'You are on the last step!'
                  : 'Up next: ${_steps[_currentStepIndex + 1]}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 55,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: isFirstStep
                            ? Colors.grey.shade200
                            : Colors.grey.shade300,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isFirstStep
                        ? null
                        : () => _goToStep(_currentStepIndex - 1),
                    child: Text(
                      'Previous',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isFirstStep ? Colors.grey : _primaryColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      if (isLastStep) {
                        _timer?.cancel();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Great job! Meal is ready to serve.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pop(context);
                      } else {
                        _goToStep(_currentStepIndex + 1);
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isLastStep ? 'Finish' : 'Next step',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isLastStep ? Icons.check : Icons.arrow_forward,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      height: 200,
      width: double.infinity,
      color: const Color(0xFFF3EAEB),
      child: Icon(Icons.restaurant, size: 48, color: _primaryColor),
    );
  }

  Widget _buildIngredientChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF9EBEC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _primaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
