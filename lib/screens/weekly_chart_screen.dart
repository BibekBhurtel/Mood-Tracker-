import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/mood.dart';

class WeeklyChartScreen extends StatefulWidget {
  final List<Mood> moods;

  const WeeklyChartScreen({super.key, required this.moods});

  @override
  State<WeeklyChartScreen> createState() => _WeeklyChartScreenState();
}

class _WeeklyChartScreenState extends State<WeeklyChartScreen> {
  int? selectedIndex;

  int moodValue(String label) {
    switch (label) {
      case 'Great':
        return 5;
      case 'Good':
        return 4;
      case 'Okay':
        return 3;
      case 'Bad':
        return 2;
      default:
        return 1; // Awful
    }
  }

  Color moodColor(String label) {
    switch (label) {
      case 'Great':
        return Colors.green;
      case 'Good':
        return Colors.lightGreen;
      case 'Okay':
        return Colors.yellow;
      case 'Bad':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  String moodEmoji(String label) {
    switch (label) {
      case 'Great':
        return '😊';
      case 'Good':
        return '🙂';
      case 'Okay':
        return '😐';
      case 'Bad':
        return '☹️';
      default:
        return '😡';
    }
  }

  String weekdayShort(DateTime d) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[d.weekday - 1];
  }

  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String keyYmd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String trendMessage(List<int?> values) {
    final first = values.take(3).whereType<int>().toList();
    final last = values.skip(4).whereType<int>().toList();

    if (first.isEmpty || last.isEmpty) return 'Log more moods to see your trend.';

    double avg(List<int> v) => v.reduce((a, b) => a + b) / v.length;

    final a1 = avg(first);
    final a2 = avg(last);

    final diff = a2 - a1;
    if (diff >= 0.6) return 'Your mood is improving this week ✅';
    if (diff <= -0.6) return 'Your mood is declining this week ⚠️';
    return 'Your mood is fairly stable this week 🙂';
  }

  String buildWeeklyReport({
    required List<DateTime> days,
    required List<Mood?> alignedMoods,
    required List<int?> alignedValues,
  }) {
    final nonNull = alignedValues.whereType<int>().toList();
    final avg = nonNull.isEmpty ? 0.0 : nonNull.reduce((a, b) => a + b) / nonNull.length;

    // Best/Worst based on value
    int? bestIndex;
    int? worstIndex;
    for (int i = 0; i < alignedValues.length; i++) {
      final v = alignedValues[i];
      if (v == null) continue;
      if (bestIndex == null || v > (alignedValues[bestIndex] ?? -999)) bestIndex = i;
      if (worstIndex == null || v < (alignedValues[worstIndex] ?? 999)) worstIndex = i;
    }

    String lineFor(int i) {
      final d = days[i];
      final m = alignedMoods[i];
      final dayName = weekdayShort(d);
      if (m == null) return '$dayName (${keyYmd(d)}): No entry';
      return '$dayName (${m.date}): ${moodEmoji(m.label)} ${m.label}${m.note.trim().isEmpty ? "" : " — ${m.note.trim()}"}';
    }

    final buffer = StringBuffer();
    buffer.writeln('MoodTracker — Weekly Summary');
    buffer.writeln('Period: ${keyYmd(days.first)} to ${keyYmd(days.last)}');
    buffer.writeln('');
    buffer.writeln('Logged days: ${nonNull.length}/7');
    buffer.writeln('Average mood: ${nonNull.isEmpty ? "-" : avg.toStringAsFixed(1)} / 5');
    buffer.writeln('Trend: ${trendMessage(alignedValues)}');

    if (bestIndex != null) {
      final m = alignedMoods[bestIndex]!;
      buffer.writeln('Best day: ${weekdayShort(days[bestIndex])} — ${moodEmoji(m.label)} ${m.label}');
    }
    if (worstIndex != null) {
      final m = alignedMoods[worstIndex]!;
      buffer.writeln('Worst day: ${weekdayShort(days[worstIndex])} — ${moodEmoji(m.label)} ${m.label}');
    }

    buffer.writeln('');
    buffer.writeln('Daily log:');
    for (int i = 0; i < days.length; i++) {
      buffer.writeln('- ${lineFor(i)}');
    }

    return buffer.toString();
  }

  Future<void> exportWeeklyReport(String report) async {
    await Clipboard.setData(ClipboardData(text: report));
    if (!mounted) return;

    // Show preview + confirmation
    // ignore: use_build_context_synchronously
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Weekly Report'),
        content: SingleChildScrollView(
          child: Text(report),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report copied to clipboard ✅')),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Map of mood per day
    final Map<String, Mood> moodByDay = {};
    for (final m in widget.moods) {
      final parsed = DateTime.tryParse(m.date);
      if (parsed != null) {
        moodByDay[keyYmd(dateOnly(parsed))] = m;
      }
    }

    final today = dateOnly(DateTime.now());
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i))); // oldest -> newest

    final alignedMoods = days.map((d) => moodByDay[keyYmd(d)]).toList();
    final alignedValues = alignedMoods.map((m) => m == null ? null : moodValue(m.label)).toList();

    final nonNull = alignedValues.whereType<int>().toList();
    final avg = nonNull.isEmpty ? 0.0 : nonNull.reduce((a, b) => a + b) / nonNull.length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 28),
            const SizedBox(width: 8),
            const Text('Weekly Overview'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Export weekly report',
            icon: const Icon(Icons.ios_share),
            onPressed: () {
              final report = buildWeeklyReport(
                days: days,
                alignedMoods: alignedMoods,
                alignedValues: alignedValues,
              );
              exportWeeklyReport(report);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: nonNull.isEmpty
            ? const Center(child: Text('No mood data yet'))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick stats
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          title: 'Average',
                          value: avg.toStringAsFixed(1),
                          subtitle: 'out of 5',
                          icon: Icons.insights,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          title: 'Logged Days',
                          value: '${nonNull.length}/7',
                          subtitle: 'this week',
                          icon: Icons.calendar_today,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F2FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      trendMessage(alignedValues),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Text(
                    'Mood Trend (Last 7 Days)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final maxBarHeight = constraints.maxHeight - 40;

                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: List.generate(7, (i) {
                                final d = days[i];
                                final mood = alignedMoods[i];
                                final v = alignedValues[i];

                                final isSelected = selectedIndex == i;

                                final barHeight = v == null ? 6.0 : (v / 5.0) * maxBarHeight;
                                final barColor = v == null ? Colors.grey.shade300 : moodColor(mood!.label);

                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => selectedIndex = i),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          tween: Tween<double>(begin: 0, end: barHeight),
                                          duration: const Duration(milliseconds: 700),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, h, _) {
                                            return AnimatedContainer(
                                              duration: const Duration(milliseconds: 150),
                                              width: isSelected ? 22 : 18,
                                              height: h,
                                              decoration: BoxDecoration(
                                                color: barColor,
                                                borderRadius: BorderRadius.circular(10),
                                                boxShadow: isSelected
                                                    ? [
                                                        BoxShadow(
                                                          color: Colors.black.withOpacity(0.12),
                                                          blurRadius: 10,
                                                          offset: const Offset(0, 4),
                                                        )
                                                      ]
                                                    : [],
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          weekdayShort(d),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          mood == null ? '—' : moodEmoji(mood.label),
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    'Tip: Tap a day bar to highlight it. Use Export to copy your weekly report.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF7F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.deepPurple),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(subtitle, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
