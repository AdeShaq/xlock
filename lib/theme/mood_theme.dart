import 'package:flutter/material.dart';

class MoodOption {
  final String label;
  final String emoji;
  final Color accentColor;
  final String description;

  const MoodOption({
    required this.label,
    required this.emoji,
    required this.accentColor,
    required this.description,
  });

  static const List<MoodOption> options = [
    MoodOption(
      label: 'Fierce Lock-In',
      emoji: '😤🔥',
      accentColor: Color(0xFFFF2D55),
      description: 'Maximum intensity and zero compromise output.',
    ),
    MoodOption(
      label: 'High Energy',
      emoji: '⚡😁',
      accentColor: Color(0xFFFF9500),
      description: 'Dynamic momentum and fast-paced execution.',
    ),
    MoodOption(
      label: 'Deep Focus',
      emoji: '🎯🧐',
      accentColor: Color(0xFF34C759),
      description: 'Laser clarity on single high-impact tasks.',
    ),
    MoodOption(
      label: 'Calm & Grounded',
      emoji: '🧘😌',
      accentColor: Color(0xFF32ADE6),
      description: 'Peaceful consecration and steady flow.',
    ),
    MoodOption(
      label: 'Resilient / Shielded',
      emoji: '🛡️😎',
      accentColor: Color(0xFF5856D6),
      description: 'Overcoming friction with disciplined resolve.',
    ),
    MoodOption(
      label: 'Low Energy / Rest',
      emoji: '😴🌧️',
      accentColor: Color(0xFF8E8E93),
      description: 'Focused recovery and essential maintenance.',
    ),
  ];

  static MoodOption fromLabel(String? label) {
    if (label == null || label.isEmpty) return options.first;
    return options.firstWhere(
      (m) => m.label.toLowerCase() == label.toLowerCase(),
      orElse: () => options.first,
    );
  }
}
