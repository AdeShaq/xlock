import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/prayer_log.dart';

class FaithScreen extends StatefulWidget {
  final AppRepository repository;

  const FaithScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<FaithScreen> createState() => _FaithScreenState();
}

class _FaithScreenState extends State<FaithScreen> {
  final TextEditingController _spokenController = TextEditingController();
  final TextEditingController _heardController = TextEditingController();
  final TextEditingController _obstacleController = TextEditingController();
  final TextEditingController _prayerRequestController = TextEditingController();
  final TextEditingController _bibleBookController = TextEditingController();
  final TextEditingController _bibleChaptersController = TextEditingController();
  final TextEditingController _bibleReflectionController = TextEditingController();
  String? _selectedCategory;
  String _selectedTranslation = 'KJV';

  @override
  void dispose() {
    _spokenController.dispose();
    _heardController.dispose();
    _obstacleController.dispose();
    _prayerRequestController.dispose();
    _bibleBookController.dispose();
    _bibleChaptersController.dispose();
    _bibleReflectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['Morning Strength', 'Purity & Resisting Temptation', 'Renewing the Mind', 'Grace After Failure', 'Strength & Perseverance'];
    final filteredVerses = _selectedCategory == null
        ? <ScriptureVerse>[]
        : widget.repository.scriptureBank.where((v) => v.category == _selectedCategory).toList();

    SpiritualCheckInEntry? todayEntry;
    for (final e in widget.repository.spiritualHistory) {
      if (e.dateString == widget.repository.todayString) {
        todayEntry = e;
        break;
      }
    }
    if (_spokenController.text.isEmpty && (todayEntry?.spokenText?.isNotEmpty ?? false)) {
      _spokenController.text = todayEntry!.spokenText!;
    }
    if (_heardController.text.isEmpty && (todayEntry?.heardText?.isNotEmpty ?? false)) {
      _heardController.text = todayEntry!.heardText!;
    }
    if (_obstacleController.text.isEmpty && (todayEntry?.preventingObstacle?.isNotEmpty ?? false)) {
      _obstacleController.text = todayEntry!.preventingObstacle!;
    }

    final bool isMorningLogged = todayEntry?.morningPrayerLogged ?? false;
    final bool isEveningLogged = todayEntry?.eveningPrayerLogged ?? false;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.spiritual.withOpacity(0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.church, color: AppColors.spiritual, size: 24),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PILLAR II · ${widget.repository.getPillarTitle('spiritual').toUpperCase()}',
                                style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text('Prayer & Scripture', style: AppTypography.displayBold(size: 22)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _showSpiritualHistoryModal,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.spiritual.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: AppColors.spiritual.withOpacity(0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history_edu, color: AppColors.spiritual, size: 16),
                              SizedBox(width: 4),
                              Text('History', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 6),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.spiritual.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_fire_department, color: AppColors.spiritual, size: 18),
                            SizedBox(width: 4),
                            Text(
                              '${widget.repository.getSpiritualStreak()} Days',
                              style: AppTypography.mono(size: 12, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Prayer Windows Card
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.surface, AppColors.surfaceElevated],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  border: Border.all(color: AppColors.spiritual.withOpacity(0.3), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.spiritual.withOpacity(0.06),
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('SCHEDULED PRAYER WINDOWS', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                        Icon(Icons.alarm, color: AppColors.spiritual, size: 18),
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildPrayerWindowRow(
                      'Morning Consecration (${widget.repository.schedule.wakeTime})', 
                      'Tap time to adjust. Consecrate your morning to God.', 
                      isMorningLogged,
                      () {
                        widget.repository.logMorningPrayer();
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Morning Prayer Logged!')));
                      },
                      onEditTime: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 7, minute: 0),
                        );
                        if (picked != null) {
                          final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
                          final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
                          final minuteStr = picked.minute.toString().padLeft(2, '0');
                          widget.repository.schedule.wakeTime = '$hour:$minuteStr $period';
                          widget.repository.saveAll();
                          setState(() {});
                        }
                      },
                    ),
                    Divider(color: AppColors.surfaceElevated, height: 24),
                    _buildPrayerWindowRow(
                      'Evening Prayer Window (${widget.repository.schedule.prayerTime})', 
                      'Tap time to adjust. Night prayer and reflection.', 
                      isEveningLogged,
                      () {
                        widget.repository.logEveningPrayer();
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evening Prayer Logged!')));
                      },
                      onEditTime: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 23, minute: 0),
                        );
                        if (picked != null) {
                          final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
                          final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
                          final minuteStr = picked.minute.toString().padLeft(2, '0');
                          widget.repository.schedule.prayerTime = '$hour:$minuteStr $period';
                          widget.repository.saveAll();
                          setState(() {});
                        }
                      },
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
              SizedBox(height: 20),

              // Full Question Check-in Card (Section 4.4)
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('FULL SPIRITUAL CHECK-IN SET', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 14),
                    Text('How did your conversation with God go today?', style: AppTypography.title(size: 16)),
                    SizedBox(height: 8),
                    _buildTextField(_spokenController, 'e.g. I prayed in the morning and thanked Him...'),
                    SizedBox(height: 18),
                    Text('What did He say or how did you feel?', style: AppTypography.title(size: 16)),
                    SizedBox(height: 8),
                    _buildTextField(_heardController, 'e.g. I felt a sense of peace...'),
                    SizedBox(height: 18),
                    Text('Is anything preventing you from connecting with Him?', style: AppTypography.title(size: 15)),
                    SizedBox(height: 8),
                    _buildTextField(_obstacleController, 'e.g. Work deadline stress, physical tiredness...'),
                    SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          widget.repository.logSpiritualCheckIn(
                            spoken: true,
                            connected: true,
                            closeness: 'closer',
                            spokenText: _spokenController.text,
                            heardText: _heardController.text,
                            obstacle: _obstacleController.text,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Full Spiritual Check-In Saved! Keep walking in faith.')),
                          );
                        },
                        icon: Icon(Icons.check, color: AppColors.bg),
                        label: Text('Save Spiritual Check-In Log', style: AppTypography.title(size: 15, color: AppColors.bg)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.spiritual,
                          padding: EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 24),

              // Quiet Time Bible Reading Card
              Builder(builder: (context) {
                final isBibleLogged = todayEntry?.bibleReadingLogged ?? false;
                if (isBibleLogged) {
                  // Show summary if already logged today
                  return Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.spiritual.withOpacity(0.5), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.menu_book, color: AppColors.spiritual, size: 20),
                            SizedBox(width: 8),
                            Text('QUIET TIME BIBLE READING', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                            const Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle, color: AppColors.spiritual, size: 14),
                                  SizedBox(width: 4),
                                  Text('Logged', style: TextStyle(color: AppColors.spiritual, fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (todayEntry?.bibleBook != null && todayEntry!.bibleBook!.isNotEmpty) ...[
                          SizedBox(height: 10),
                          Text('📖 ${todayEntry.bibleBook}${todayEntry.bibleChapters != null && todayEntry.bibleChapters!.isNotEmpty ? ' · Ch. ${todayEntry.bibleChapters}' : ''}',
                            style: AppTypography.title(size: 15)),
                        ],
                        if (todayEntry?.bibleReflection != null && todayEntry!.bibleReflection!.isNotEmpty) ...[
                          SizedBox(height: 6),
                          Text(todayEntry.bibleReflection!, style: AppTypography.body(size: 13, color: AppColors.textMuted).copyWith(height: 1.5, fontStyle: FontStyle.italic)),
                        ],
                        SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () {
                            _bibleBookController.text = todayEntry?.bibleBook ?? '';
                            _bibleChaptersController.text = todayEntry?.bibleChapters ?? '';
                            _bibleReflectionController.text = todayEntry?.bibleReflection ?? '';
                            setState(() {});
                            _showBibleReadingDialog(context);
                          },
                          icon: Icon(Icons.edit, size: 16, color: AppColors.textMuted),
                          label: Text('Edit today\'s entry', style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 400.ms);
                }

                return Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.menu_book, color: AppColors.spiritual, size: 20),
                          SizedBox(width: 8),
                          Text('QUIET TIME BIBLE READING', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text('Log your Bible study from quiet time', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
                      SizedBox(height: 16),
                      Text('Book', style: AppTypography.title(size: 14)),
                      SizedBox(height: 6),
                      TextField(
                        controller: _bibleBookController,
                        style: AppTypography.body(size: 14),
                        decoration: InputDecoration(
                          hintText: 'e.g. John, Psalms, Romans',
                          hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      SizedBox(height: 12),
                      Text('Chapter(s) Read', style: AppTypography.title(size: 14)),
                      SizedBox(height: 6),
                      TextField(
                        controller: _bibleChaptersController,
                        style: AppTypography.body(size: 14),
                        decoration: InputDecoration(
                          hintText: 'e.g. 3, 3-5, 1-3',
                          hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      SizedBox(height: 12),
                      Text('Reflection / Notes', style: AppTypography.title(size: 14)),
                      SizedBox(height: 6),
                      TextField(
                        controller: _bibleReflectionController,
                        maxLines: 3,
                        style: AppTypography.body(size: 14),
                        decoration: InputDecoration(
                          hintText: 'What spoke to you from the Word today?',
                          hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final book = _bibleBookController.text.trim();
                            final chapters = _bibleChaptersController.text.trim();
                            final reflection = _bibleReflectionController.text.trim();
                            if (book.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please enter the book you read.')),
                              );
                              return;
                            }
                            widget.repository.logBibleReading(
                              book: book,
                              chapters: chapters.isEmpty ? null : chapters,
                              reflection: reflection.isEmpty ? null : reflection,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Bible reading logged! Keep in the Word. 📖')),
                            );
                            setState(() {});
                          },
                          icon: Icon(Icons.bookmark_add, color: AppColors.bg),
                          label: Text('Log Bible Reading', style: AppTypography.title(size: 15, color: AppColors.bg)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.spiritual,
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0);
              }),
              SizedBox(height: 24),

              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SPECIFIC PRAYER REQUESTS', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 14),
                    Text('Is there anything specific you want God to help you with today?', style: AppTypography.title(size: 16)),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _prayerRequestController,
                            style: AppTypography.body(size: 14),
                            decoration: InputDecoration(
                              hintText: 'e.g. Guidance on a specific project...',
                              hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        IconButton(
                          onPressed: () {
                            if (_prayerRequestController.text.trim().isNotEmpty) {
                              widget.repository.addPrayerRequest(_prayerRequestController.text);
                              _prayerRequestController.clear();
                              setState(() {});
                            }
                          },
                          icon: Icon(Icons.add, color: AppColors.bg),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.spiritual,
                            padding: EdgeInsets.all(12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        )
                      ],
                    ),
                    SizedBox(height: 16),
                    if (widget.repository.prayerRequests.where((p) => !p.isAnswered).isNotEmpty) ...[
                      Text('Active Prayers Tracking:', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                      SizedBox(height: 8),
                      ...widget.repository.prayerRequests.where((p) => !p.isAnswered).map((p) => Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.spiritual.withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Expanded(child: Text(p.requestText, style: AppTypography.body(size: 14))),
                              IconButton(
                                onPressed: () {
                                  widget.repository.answerPrayerRequest(p.id);
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prayer Answered. Praise God!')));
                                },
                                icon: Icon(Icons.check_circle_outline, color: AppColors.spiritual),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                              ),
                              SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  widget.repository.deletePrayerRequest(p.id);
                                  setState(() {});
                                },
                                icon: Icon(Icons.close, color: AppColors.textMuted, size: 20),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                        ),
                      )).toList(),
                    ]
                  ],
                ),
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1, end: 0),
              SizedBox(height: 24),

              // Scripture Bank Carousel Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('CURATED SCRIPTURE BANK', style: AppTypography.mono(size: 12, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.w700)),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedTranslation,
                        icon: Icon(Icons.arrow_drop_down, color: AppColors.spiritual, size: 16),
                        dropdownColor: AppColors.surfaceElevated,
                        style: AppTypography.mono(size: 11, color: AppColors.textPrimary),
                        items: ['KJV', 'AMP', 'ESV', 'TPT'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedTranslation = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    final isSel = _selectedCategory == cat;
                    return Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat, style: AppTypography.mono(size: 11, color: isSel ? Colors.white : AppColors.textPrimary)),
                        selected: isSel,
                        selectedColor: AppColors.spiritual,
                        backgroundColor: AppColors.surfaceElevated,
                        onSelected: (sel) {
                          setState(() {
                            if (isSel) {
                              _selectedCategory = null; // collapse
                            } else {
                              _selectedCategory = cat; // expand
                            }
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 16),
              if (_selectedCategory != null)
                ...filteredVerses.map((verse) {
                  return Container(
                    margin: EdgeInsets.only(bottom: 14),
                    padding: EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.surfaceElevated),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(verse.category.toUpperCase(), style: AppTypography.mono(size: 10, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                            Text(verse.reference, style: AppTypography.mono(size: 13, color: AppColors.textPrimary).copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text('« ${verse.texts[_selectedTranslation] ?? verse.texts['KJV']} »', style: AppTypography.body(size: 14).copyWith(height: 1.5, fontStyle: FontStyle.italic)),
                      ],
                    ),
                  );
                }).toList(),
              SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        backgroundColor: AppColors.surfaceElevated,
                        title: Text('Reset Spiritual Data?', style: AppTypography.title(size: 18)),
                        content: Text('This will clear today\'s check-in and prayer logs.', style: AppTypography.body(size: 14)),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel')),
                          TextButton(
                            onPressed: () {
                              widget.repository.resetTodaySpiritual();
                              Navigator.pop(c);
                              setState(() {});
                            },
                            child: Text('Reset', style: TextStyle(color: AppColors.recoveryRed)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: Icon(Icons.refresh, color: AppColors.textMuted, size: 18),
                  label: Text('Reset Today\'s Spiritual Log', style: AppTypography.title(size: 14, color: AppColors.textMuted)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: AppColors.textMuted.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              SizedBox(height: 32),
              
              // Weekly Analysis
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.spiritual.withOpacity(0.2), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.insights, color: AppColors.spiritual, size: 18),
                        SizedBox(width: 8),
                        Text('7-DAY SPIRITUAL ANALYSIS', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      _generateWeeklyAnalysis(),
                      style: AppTypography.body(size: 14, color: AppColors.textMuted).copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  void _showBibleReadingDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Bible Reading', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _bibleBookController,
              style: TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Book', labelStyle: TextStyle(color: AppColors.textMuted)),
            ),
            TextField(
              controller: _bibleChaptersController,
              style: TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Chapter(s)', labelStyle: TextStyle(color: AppColors.textMuted)),
            ),
            TextField(
              controller: _bibleReflectionController,
              maxLines: 3,
              style: TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Reflection / Notes', labelStyle: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('CANCEL', style: TextStyle(color: AppColors.textMuted))),
          ElevatedButton(
            onPressed: () {
              widget.repository.logBibleReading(
                book: _bibleBookController.text.trim(),
                chapters: _bibleChaptersController.text.trim().isEmpty ? null : _bibleChaptersController.text.trim(),
                reflection: _bibleReflectionController.text.trim().isEmpty ? null : _bibleReflectionController.text.trim(),
              );
              Navigator.pop(ctx);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.spiritual),
            child: Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerWindowRow(String title, String subtitle, bool isCompleted, VoidCallback onLog, {VoidCallback? onEditTime}) {
    return Row(
      children: [
        Icon(
          isCompleted ? Icons.check_circle : Icons.schedule,
          color: isCompleted ? AppColors.spiritual : AppColors.textMuted,
          size: 24,
        ),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: AppTypography.title(size: 15))),
                  if (onEditTime != null)
                    IconButton(
                      icon: Icon(Icons.edit_calendar, color: AppColors.spiritual, size: 18),
                      onPressed: onEditTime,
                      tooltip: 'Change prayer time',
                    ),
                ],
              ),
              SizedBox(height: 2),
              Text(subtitle, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
        if (!isCompleted)
          TextButton(
            onPressed: onLog,
            child: Text('Log Prayer', style: AppTypography.body(size: 12, weight: FontWeight.w600, color: AppColors.spiritual)),
          ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: AppTypography.body(size: 14),
      maxLines: 4,
      minLines: 1,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  String _generateWeeklyAnalysis() {
    final history = widget.repository.spiritualHistory;
    if (history.isEmpty) return "No spiritual logs yet. Start building your foundation today by consecrating your morning.";

    int fullyCompleted = 0;
    int partialCompleted = 0;
    DateTime now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      DateTime day = now.subtract(Duration(days: i));
      String ds = '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      try {
        var h = history.firstWhere((e) => e.dateString == ds);
        var l = widget.repository.getDailyLogForDate(ds); // fallback
        
        // strict completion means morning + evening + full checkin
        bool hasSpoken = h.spokenText != null && h.spokenText!.isNotEmpty;
        if (h.morningPrayerLogged && h.eveningPrayerLogged && hasSpoken) {
          fullyCompleted++;
        } else if (h.morningPrayerLogged || h.eveningPrayerLogged || hasSpoken) {
          partialCompleted++;
        }
      } catch (_) {}
    }

    if (fullyCompleted == 7) {
      return "Excellent consistency. You've fully locked in your spiritual foundation every day this week. The compound effect is working.";
    } else if (fullyCompleted >= 4) {
      return "Good momentum. You are prioritizing your connection with God, but there's room to be more disciplined. Aim for 7/7.";
    } else if (partialCompleted > 0) {
      return "You have partial logs, meaning you're trying, but the discipline is leaking. Make your morning and evening windows non-negotiable.";
    } else {
      return "Your spiritual pillar is currently weak. Re-establish your baseline immediately. Start with tomorrow morning's consecration.";
    }
  }

  void _showSpiritualHistoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final history = widget.repository.spiritualHistory.toList()
          ..sort((a, b) => b.dateString.compareTo(a.dateString));

        return Container(
          padding: EdgeInsets.all(24),
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_edu, color: AppColors.spiritual, size: 22),
                      SizedBox(width: 8),
                      Text('SPIRITUAL LOGS & PRAYER HISTORY', style: AppTypography.mono(size: 13, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: history.isEmpty
                    ? Center(child: Text('No spiritual logs recorded yet', style: AppTypography.body(size: 14, color: AppColors.textMuted)))
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, idx) {
                          final item = history[idx];
                          return Container(
                            margin: EdgeInsets.only(bottom: 14),
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.spiritual.withOpacity(0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${item.dateString}${item.loggedTimeStr != null ? ' · ${item.loggedTimeStr}' : ''}', style: AppTypography.title(size: 14, color: AppColors.spiritual)),
                                    Row(
                                      children: [
                                        if (item.morningPrayerLogged)
                                          Container(
                                            margin: EdgeInsets.only(right: 4),
                                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                            child: Text('🌅 Morning', style: AppTypography.mono(size: 9, color: AppColors.spiritual)),
                                          ),
                                        if (item.eveningPrayerLogged)
                                          Container(
                                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.spiritual.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                            child: Text('🌌 Evening', style: AppTypography.mono(size: 9, color: AppColors.spiritual)),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (item.spokenText != null && item.spokenText!.isNotEmpty) ...[
                                  SizedBox(height: 8),
                                  Text('🗣️ What I Spoke to God:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                  Text(item.spokenText!, style: AppTypography.body(size: 13)),
                                ],
                                if (item.heardText != null && item.heardText!.isNotEmpty) ...[
                                  SizedBox(height: 8),
                                  Text('\uD83D\uDD4A\uFE0F What I Heard from the Spirit:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                  Text(item.heardText!, style: AppTypography.body(size: 13, color: AppColors.spiritual)),
                                ],
                                if (item.preventingObstacle != null && item.preventingObstacle!.isNotEmpty) ...[
                                  SizedBox(height: 8),
                                  Text('\uD83D\uDEE1\uFE0F Obstacles Overcome:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                  Text(item.preventingObstacle!, style: AppTypography.body(size: 12, color: AppColors.textMuted)),
                                ],
                                if (item.bibleReadingLogged) ...[
                                  SizedBox(height: 8),
                                  Text('\uD83D\uDCD6 Bible Reading:', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                                  Text(
                                    '${item.bibleBook ?? 'Logged'}${item.bibleChapters != null && item.bibleChapters!.isNotEmpty ? ' · Ch. ${item.bibleChapters}' : ''}',
                                    style: AppTypography.body(size: 13, color: AppColors.spiritual),
                                  ),
                                  if (item.bibleReflection != null && item.bibleReflection!.isNotEmpty)
                                    Text(item.bibleReflection!, style: AppTypography.body(size: 12, color: AppColors.textMuted).copyWith(fontStyle: FontStyle.italic)),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

