import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/mood.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Mood> moods = [];

  final moodLabels = const ['Great', 'Good', 'Okay', 'Bad', 'Awful'];

  String selectedFilter = 'All';
  String query = '';
  bool newestFirst = true;

  @override
  void initState() {
    super.initState();
    loadMoods();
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

  Future<void> deleteMood(int indexInOriginalList) async {
    setState(() => moods.removeAt(indexInOriginalList));
    await persistMoods();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Entry deleted')),
    );
  }

  Future<void> editMood(int indexInOriginalList) async {
    final current = moods[indexInOriginalList];
    int selectedIndex = moodLabels.indexOf(current.label);
    if (selectedIndex < 0) selectedIndex = 0;

    final noteController = TextEditingController(text: current.note);

    final result = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Edit Mood'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedIndex,
                items: List.generate(moodLabels.length, (i) {
                  return DropdownMenuItem(
                    value: i,
                    child: Text('${moodEmoji(moodLabels[i])}  ${moodLabels[i]}'),
                  );
                }),
                onChanged: (v) => selectedIndex = v ?? selectedIndex,
                decoration: const InputDecoration(labelText: 'Mood'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        );
      },
    );

    if (result != true) return;

    setState(() {
      moods[indexInOriginalList] = Mood(
        label: moodLabels[selectedIndex],
        note: noteController.text.trim(),
        date: current.date,
      );
    });

    await persistMoods();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Entry updated')),
    );
  }

  List<MapEntry<int, Mood>> getFilteredIndexed() {
    // keep original indices so edit/delete works even after filtering/sorting
    final indexed = moods.asMap().entries.toList();

    final q = query.trim().toLowerCase();

    final filtered = indexed.where((entry) {
      final m = entry.value;

      final filterOk = selectedFilter == 'All' || m.label == selectedFilter;

      final note = m.note.toLowerCase();
      final label = m.label.toLowerCase();
      final date = m.date.toLowerCase();
      final searchOk = q.isEmpty || note.contains(q) || label.contains(q) || date.contains(q);

      return filterOk && searchOk;
    }).toList();

    int compareDates(Mood a, Mood b) {
      final da = DateTime.tryParse(a.date) ?? DateTime(1970);
      final db = DateTime.tryParse(b.date) ?? DateTime(1970);
      return newestFirst ? db.compareTo(da) : da.compareTo(db);
    }

    filtered.sort((x, y) => compareDates(x.value, y.value));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final list = getFilteredIndexed();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 28),
            const SizedBox(width: 8),
            const Text('History'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: newestFirst ? 'Sorting: Newest first' : 'Sorting: Oldest first',
            onPressed: () => setState(() => newestFirst = !newestFirst),
            icon: Icon(newestFirst ? Icons.south : Icons.north),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search + filter UI
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: 'Search by mood, note, or date...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _chip('All'),
                const SizedBox(width: 8),
                ...moodLabels.map((m) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _chip(m),
                    )),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                      moods.isEmpty
                          ? 'No mood history yet'
                          : 'No results. Try a different filter/search.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final originalIndex = list[i].key;
                      final m = list[i].value;
                      final c = moodColor(m.label);

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') editMood(originalIndex);
                              if (value == 'delete') deleteMood(originalIndex);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label) {
    final selected = selectedFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => selectedFilter = label),
    );
  }
}
