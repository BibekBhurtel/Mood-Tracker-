import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mood.dart';
import '../widgets/mood_selector.dart';
import 'history_screen.dart';
import 'weekly_chart_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedMood = -1;
  String username = 'User';
  final TextEditingController noteController = TextEditingController();
  List<Mood> moods = [];

  final moodLabels = const ['Great', 'Good', 'Okay', 'Bad', 'Awful'];

  @override
  void initState() {
    super.initState();
    loadUsername();
    loadMoods();
  }

  Future<void> loadUsername() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      username = prefs.getString('username') ?? 'User';
    });
  }

  Future<void> loadMoods() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('moods');
    if (data == null) {
      setState(() => moods = []);
      return;
    }
    final decoded = jsonDecode(data) as List;
    setState(() {
      moods = decoded.map((e) => Mood.fromJson(e)).toList();
    });
  }

  Future<void> persistMoods() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'moods',
      jsonEncode(moods.map((e) => e.toJson()).toList()),
    );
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
        return 1;
    }
  }

  String todayYmd() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  double weeklyAverage() {
    final today = DateTime.now();
    final cutoff = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));

    final values = <int>[];
    for (final m in moods) {
      final dt = DateTime.tryParse(m.date);
      if (dt != null) {
        final only = DateTime(dt.year, dt.month, dt.day);
        if (!only.isBefore(cutoff)) values.add(moodValue(m.label));
      }
    }
    if (values.isEmpty) return 0.0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  int weeklyLoggedDays() {
    final today = DateTime.now();
    final cutoff = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));
    final set = <String>{};

    for (final m in moods) {
      final dt = DateTime.tryParse(m.date);
      if (dt != null) {
        final only = DateTime(dt.year, dt.month, dt.day);
        if (!only.isBefore(cutoff)) set.add('${only.year}-${only.month}-${only.day}');
      }
    }
    return set.length;
  }

  Future<void> saveMood() async {
    if (selectedMood == -1) return;

    final mood = Mood(
      label: moodLabels[selectedMood],
      note: noteController.text.trim(),
      date: todayYmd(),
    );

    setState(() {
      moods.insert(0, mood);
      selectedMood = -1;
      noteController.clear();
    });

    await persistMoods();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mood saved successfully 💜')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avg = weeklyAverage();
    final logged = weeklyLoggedDays();

    return Scaffold(
      appBar: AppBar(
  title: Row(
    children: [
      Image.asset(
        'assets/images/logo.png',
        height: 28,
      ),
      const SizedBox(width: 8),
      const Text('MoodTracker'),
    ],
  ),
),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (i) async {
          if (i == 1) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            );
            await loadMoods();
          } else if (i == 2) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WeeklyChartScreen(moods: moods)),
            );
            await loadMoods();
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Week'),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting card
            // Greeting card
Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: const Color(0xFFF7F2FF),
    borderRadius: BorderRadius.circular(16),
  ),
  child: Row(
    children: [
      Image.asset(
        'assets/images/logo.png',
        height: 36,
      ),
      const SizedBox(width: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, $username!',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'How are you feeling today?',
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ),
    ],
  ),
),


            const SizedBox(height: 14),

            // Summary cards
            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    title: 'Average',
                    value: avg == 0.0 ? '-' : avg.toStringAsFixed(1),
                    subtitle: 'out of 5',
                    icon: Icons.insights,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summaryCard(
                    title: 'Logged Days',
                    value: '$logged/7',
                    subtitle: 'this week',
                    icon: Icons.calendar_today,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            const Text(
              'Track your mood',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Mood selector widget
            MoodSelector(
              selectedMood: selectedMood,
              onSelect: (i) => setState(() => selectedMood = i),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: noteController,
              decoration: InputDecoration(
                hintText: 'Add a note (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedMood == -1 ? null : saveMood,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Mood',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Recent Entries',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (moods.isEmpty)
              Text(
                'No moods logged yet. Start tracking today!',
                style: TextStyle(color: Colors.grey.shade700),
              )
            else
              ...moods.take(3).map((m) {
                final c = moodColor(m.label);
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c.withOpacity(0.20),
                        shape: BoxShape.circle,
                        border: Border.all(color: c, width: 1.2),
                      ),
                      child: Center(
                        child: Text(
                          moodEmoji(m.label),
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                    title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(m.note.isEmpty ? 'No note added' : m.note),
                    trailing: Text(m.date),
                  ),
                );
              }),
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
