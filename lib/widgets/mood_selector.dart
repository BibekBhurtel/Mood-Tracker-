import 'package:flutter/material.dart';

class MoodSelector extends StatelessWidget {
  final int selectedMood;
  final ValueChanged<int> onSelect;

  const MoodSelector({
    super.key,
    required this.selectedMood,
    required this.onSelect,
  });

  static const moods = [
    {'emoji': '😊', 'color': Colors.green, 'label': 'Great'},
    {'emoji': '🙂', 'color': Colors.lightGreen, 'label': 'Good'},
    {'emoji': '😐', 'color': Colors.yellow, 'label': 'Okay'},
    {'emoji': '☹️', 'color': Colors.orange, 'label': 'Bad'},
    {'emoji': '😡', 'color': Colors.red, 'label': 'Awful'},
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(moods.length, (index) {
        final isSelected = selectedMood == index;
        final color = moods[index]['color'] as Color;

        return GestureDetector(
          onTap: () => onSelect(index),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.all(isSelected ? 13 : 11),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? color.withOpacity(0.95) : color.withOpacity(0.22),
                  border: Border.all(
                    color: isSelected ? color : color.withOpacity(0.35),
                    width: isSelected ? 2.5 : 1.2,
                  ),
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
                child: Text(
                  moods[index]['emoji'] as String,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                moods[index]['label'] as String,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? Colors.black : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
