class Mood {
  final String label;
  final String note;
  final String date;

  Mood({
    required this.label,
    required this.note,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'note': note,
        'date': date,
      };

  factory Mood.fromJson(Map<String, dynamic> json) {
    return Mood(
      label: json['label'],
      note: json['note'],
      date: json['date'],
    );
  }
}
