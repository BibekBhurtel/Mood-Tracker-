import 'package:flutter/material.dart';
import '../models/mood.dart';

class MoodCard extends StatelessWidget {
  final Mood mood;
  final String emoji;

  const MoodCard({
    super.key,
    required this.mood,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Text(
          emoji,
          style: const TextStyle(fontSize: 26),
        ),

        
        title: Text(mood.label),

        subtitle: Text(mood.note),

       
        trailing: Text(mood.date),
      ),
    );
  }
}
