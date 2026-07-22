import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/widgets/workout_history_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

/// Reverse-chronological workout history: an ink header with title, a stat and
/// a slim date strip, over a feed grouped by day (newest first). Self-contained
/// and shared by the client and trainer screens.
class WorkoutHistoryFeed extends StatefulWidget {
  final List<WorkoutHistoryModel> histories;
  final String title;
  final bool showBack;
  final VoidCallback? onBack;

  const WorkoutHistoryFeed({
    super.key,
    required this.histories,
    required this.title,
    this.showBack = false,
    this.onBack,
  });

  @override
  State<WorkoutHistoryFeed> createState() => _WorkoutHistoryFeedState();
}

class _WorkoutHistoryFeedState extends State<WorkoutHistoryFeed> {
  DateTime? _selectedDay; // null = show the full feed

  bool _sameDay(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;

  List<WorkoutHistoryModel> get _sorted {
    return [...widget.histories]
      ..sort((a, b) => b.workoutLogDate.compareTo(a.workoutLogDate));
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final sorted = _sorted;
    final earliest =
        sorted.isEmpty ? DateTime(now.year - 1) : sorted.last.workoutLogDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay ?? now,
      firstDate: DateTime(earliest.year, earliest.month, earliest.day),
      lastDate: now,
      helpText: 'Jump to a date',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: FitFlexTokens.peach,
            onPrimary: FitFlexTokens.ink,
            surface: FitFlexTokens.surface,
            onSurface: FitFlexTokens.ink,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _selectedDay = picked);
  }

  String _sectionLabel(DateTime d) {
    final now = DateTime.now();
    if (_sameDay(d, now)) return 'Today';
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return intl.DateFormat('EEEE, d MMMM').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sorted;
    final visible = _selectedDay == null
        ? sorted
        : sorted
            .where((h) => _sameDay(h.workoutLogDate, _selectedDay))
            .toList();

    return Column(
      children: [
        _header(sorted.length),
        Expanded(
          child: visible.isEmpty
              ? _emptyState()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    FitFlexTokens.space16,
                    FitFlexTokens.space16,
                    FitFlexTokens.space16,
                    FitFlexTokens.space24,
                  ),
                  itemCount: visible.length,
                  itemBuilder: (context, i) => _daySection(visible[i]),
                ),
        ),
      ],
    );
  }

  Widget _header(int count) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: FitFlexTokens.ink,
        borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(FitFlexTokens.radiusXl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(
            top: FitFlexTokens.space16,
            bottom: FitFlexTokens.space16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: FitFlexTokens.space16),
                child: Row(
                  children: [
                    if (widget.showBack) ...[
                      GestureDetector(
                        onTap: widget.onBack,
                        child: const Icon(Icons.arrow_back_rounded,
                            color: FitFlexTokens.onInk, size: 22),
                      ),
                      const SizedBox(width: FitFlexTokens.space12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              style: FitFlexTokens.title
                                  .copyWith(color: FitFlexTokens.onInk)),
                          const SizedBox(height: 2),
                          Text(
                            '$count session${count == 1 ? '' : 's'} logged',
                            style: FitFlexTokens.caption
                                .copyWith(color: FitFlexTokens.onInkMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: FitFlexTokens.space12),
                    GestureDetector(
                      onTap: () => _pickDate(context),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: FitFlexTokens.onInk.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.calendar_month_rounded,
                            color: FitFlexTokens.onInk, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FitFlexTokens.space16),
              _dateStrip(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateStrip() {
    // Every logged day (newest first), so the quick-jump reaches the whole
    // history — not an arbitrary recent window.
    final loggedDays = _sorted.map((h) => h.workoutLogDate).toList();
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: FitFlexTokens.space16),
        children: [
          _AllChip(
            selected: _selectedDay == null,
            onTap: () => setState(() => _selectedDay = null),
          ),
          const SizedBox(width: FitFlexTokens.space8),
          ...loggedDays.map((d) => Padding(
                padding: const EdgeInsets.only(right: FitFlexTokens.space8),
                child: _DayChip(
                  day: d,
                  selected: _sameDay(d, _selectedDay),
                  onTap: () => setState(() => _selectedDay = d),
                ),
              )),
        ],
      ),
    );
  }

  Widget _daySection(WorkoutHistoryModel model) {
    final exercises = model.exerciseModels;
    final avg = exercises.isEmpty
        ? 0
        : (exercises.map(historyExerciseCompletion).reduce((a, b) => a + b) /
                exercises.length)
            .round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
              left: FitFlexTokens.space4, bottom: FitFlexTokens.space8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_sectionLabel(model.workoutLogDate),
                  style: FitFlexTokens.bodyStrong),
              Text(
                '${exercises.length} exercise${exercises.length == 1 ? '' : 's'} · $avg%',
                style: FitFlexTokens.caption,
              ),
            ],
          ),
        ),
        ...exercises.map((e) => WorkoutHistoryCard(exercise: e)),
        const SizedBox(height: FitFlexTokens.space8),
      ],
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: FitFlexTokens.peachTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history_rounded,
                size: 32, color: FitFlexTokens.peachDeep),
          ),
          const SizedBox(height: FitFlexTokens.space16),
          Text(
            _selectedDay == null
                ? 'No workouts logged yet'
                : 'No workout on this day',
            style: FitFlexTokens.titleSm,
          ),
          const SizedBox(height: FitFlexTokens.space4),
          Text(
            _selectedDay == null
                ? 'Completed workouts will show up here.'
                : 'Pick another day or tap All.',
            style: FitFlexTokens.caption,
          ),
        ],
      ),
    );
  }
}

class _AllChip extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  const _AllChip({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: FitFlexTokens.space16),
        decoration: BoxDecoration(
          color: selected
              ? FitFlexTokens.peach
              : FitFlexTokens.onInk.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
        ),
        child: Text(
          'All',
          style: FitFlexTokens.label.copyWith(
            color: selected ? FitFlexTokens.ink : FitFlexTokens.onInk,
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;
  const _DayChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color dayColor = selected ? FitFlexTokens.ink : FitFlexTokens.onInk;
    final Color monthColor =
        selected ? FitFlexTokens.peachTextDeep : FitFlexTokens.onInkMuted;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? FitFlexTokens.peach
              : FitFlexTokens.onInk.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(intl.DateFormat('MMM').format(day).toUpperCase(),
                style: FitFlexTokens.overline.copyWith(color: monthColor)),
            const SizedBox(height: 2),
            Text('${day.day}',
                style: FitFlexTokens.bodyStrong.copyWith(color: dayColor)),
          ],
        ),
      ),
    );
  }
}
