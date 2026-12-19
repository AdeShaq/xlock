import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../theme/mood_theme.dart';
import '../data/app_repository.dart';
import 'app_shell.dart';

class DailyEvaluationScreen extends StatefulWidget {
  final AppRepository repository;

  const DailyEvaluationScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<DailyEvaluationScreen> createState() => _DailyEvaluationScreenState();
}

class _DailyEvaluationScreenState extends State<DailyEvaluationScreen> {
  int _currentQuestion = 0;
  
  final List<Map<String, dynamic>> _questions = [
    {
      'question': 'How are you feeling today?',
      'subtitle': 'Select your current mood to set today\'s app accent & focus theme.',
      'isMood': true,
      'options': MoodOption.options.map((m) => '${m.emoji} ${m.label}').toList(),
    },
    {
      'question': 'How many hours did you sleep last night?',
      'subtitle': 'Sleep hygiene check.',
      'options': ['Less than 5', '5-6 hours', '7-8 hours', '8+ hours'],
    },
    {
      'question': 'What is your primary goal for today?',
      'subtitle': 'Anchor your day on a core outcome.',
      'options': ['Deep Focus', 'Recovery', 'Planning/Admin', 'Learning'],
    },
    {
      'question': 'Have you committed today to God?',
      'subtitle': 'Spiritual alignment & prayer.',
      'options': ['Not yet', 'Yes, briefly', 'Yes, deeply connected'],
    }
  ];

  final Map<int, String> _answers = {};

  void _nextQuestion(String answer) {
    _answers[_currentQuestion] = answer;
    
    if (_currentQuestion == 0) {
      // Save mood option
      for (final option in MoodOption.options) {
        if (answer.contains(option.label)) {
          widget.repository.todayLog.mood = option.label;
          break;
        }
      }
    }

    if (_currentQuestion < _questions.length - 1) {
      setState(() {
        _currentQuestion++;
      });
    } else {
      _finishEvaluation();
    }
  }

  void _finishEvaluation() {
    widget.repository.completeDailyEvaluation();
    widget.repository.saveAll();
    
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => AppShell(repository: widget.repository)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentQ = _questions[_currentQuestion];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'DAILY EVALUATION & MOOD',
                    style: AppTypography.mono(size: 11, color: AppColors.work).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700),
                  ),
                  Row(
                    children: [
                      Text(
                        widget.repository.profile.firstName,
                        style: AppTypography.mono(size: 11, color: AppColors.textMuted),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textMuted, size: 20),
                        tooltip: 'Skip to Home',
                        onPressed: () {
                          widget.repository.completeDailyEvaluation();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => AppShell(repository: widget.repository)),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms),
              SizedBox(height: 10),
              Row(
                children: List.generate(_questions.length, (index) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: index <= _currentQuestion ? AppColors.work : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
              SizedBox(height: 30),
              
              Text(
                currentQ['question'],
                style: AppTypography.displayBold(size: 26, color: AppColors.textPrimary),
              ).animate(key: ValueKey(_currentQuestion)).fadeIn(duration: 300.ms).slideX(begin: 0.08, end: 0),
              
              SizedBox(height: 6),
              Text(
                currentQ['subtitle'] ?? '',
                style: AppTypography.body(size: 13, color: AppColors.textMuted),
              ),
              SizedBox(height: 24),
              
              Expanded(
                child: _currentQuestion == 0
                    ? ListView.builder(
                        itemCount: MoodOption.options.length,
                        itemBuilder: (context, index) {
                          final mood = MoodOption.options[index];
                          return Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () {
                                widget.repository.setTodayMood(mood.label);
                                _nextQuestion('${mood.emoji} ${mood.label}');
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: mood.accentColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: mood.accentColor, width: 1.5),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: mood.accentColor.withValues(alpha: 0.25),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(mood.emoji, style: TextStyle(fontSize: 24)),
                                    ),
                                    SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            mood.label,
                                            style: AppTypography.title(size: 16, color: mood.accentColor),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            mood.description,
                                            style: AppTypography.body(size: 12, color: AppColors.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.arrow_forward_ios, color: mood.accentColor, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ).animate(key: ValueKey('mood-$index')).fadeIn(delay: Duration(milliseconds: 60 * index)).slideY(begin: 0.08, end: 0);
                        },
                      )
                    : ListView.builder(
                        itemCount: currentQ['options'].length,
                        itemBuilder: (context, index) {
                          final option = currentQ['options'][index];
                          return Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () => _nextQuestion(option),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.work.withValues(alpha: 0.2)),
                                ),
                                child: Text(
                                  option,
                                  style: AppTypography.title(size: 15),
                                ),
                              ),
                            ),
                          ).animate(key: ValueKey('$_currentQuestion-$index')).fadeIn(delay: Duration(milliseconds: 60 * index)).slideY(begin: 0.08, end: 0);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
