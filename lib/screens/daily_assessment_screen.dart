import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';

class DailyAssessmentScreen extends StatefulWidget {
  final AppRepository repository;
  
  const DailyAssessmentScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<DailyAssessmentScreen> createState() => _DailyAssessmentScreenState();
}

class _DailyAssessmentScreenState extends State<DailyAssessmentScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  
  late List<String> _selectedQuestions;
  final Map<String, String> _answers = {};
  final Map<String, TextEditingController> _controllers = {};

  final List<String> _questionBank = [
    "How are you spending the day today?",
    "What will you be working on for the day?",
    "What is the single most important task you must complete today?",
    "How is your physical energy level right now (1-10) and why?",
    "What distracted you yesterday that you must avoid today?",
    "Are your current habits aligning with your ultimate goal?",
    "What is one thing you can do today to improve your mental clarity?",
    "Who or what are you allowing to steal your time?",
    "How are you going to push yourself outside of your comfort zone today?",
    "What is your primary focus for the lock-in block today?",
    "What are you grateful for right now?",
    "If today was your last day to make progress, what would you do differently?",
  ];

  @override
  void initState() {
    super.initState();
    final random = Random();
    final shuffled = List<String>.from(_questionBank)..shuffle(random);
    _selectedQuestions = shuffled.take(3).toList();
    
    for (var q in _selectedQuestions) {
      _controllers[q] = TextEditingController();
      _answers[q] = '';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _nextPage() {
    if (_currentIndex < _selectedQuestions.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      widget.repository.completeDailyAssessment(_answers);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('DAILY ASSESSMENT', style: AppTypography.mono(color: AppColors.calmRed, size: 12)),
                  Row(
                    children: [
                      Text('${_currentIndex + 1}/${_selectedQuestions.length}', style: AppTypography.mono(color: AppColors.textMuted)),
                      if (DateTime.now().hour < 22)
                        IconButton(
                          icon: Icon(Icons.close, color: AppColors.textMuted),
                          onPressed: () {
                            widget.repository.showDailyAssessment = false;
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _selectedQuestions.length,
              backgroundColor: AppColors.surface,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.calmRed),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemCount: _selectedQuestions.length,
                itemBuilder: (context, index) {
                  final question = _selectedQuestions[index];
                  return Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          question,
                          style: AppTypography.title(size: 28),
                        ),
                        SizedBox(height: 32),
                        TextField(
                          controller: _controllers[question],
                          onChanged: (val) {
                            _answers[question] = val;
                            setState(() {});
                          },
                          maxLines: 4,
                          style: AppTypography.body(size: 16),
                          decoration: InputDecoration(
                            hintText: "Enter your answer...",
                            hintStyle: AppTypography.body(color: AppColors.textMuted),
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _answers[_selectedQuestions[_currentIndex]]!.trim().isEmpty ? null : _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.calmRed,
                    disabledBackgroundColor: AppColors.surfaceElevated,
                    padding: EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                  ),
                  child: Text(
                    _currentIndex == _selectedQuestions.length - 1 ? 'FINISH & START DAY' : 'NEXT',
                    style: AppTypography.title(size: 16, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
