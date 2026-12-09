class SavedItem {
  const SavedItem({required this.id, required this.type, required this.title, required this.subtitle, required this.details, required this.savedAt});
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String details;
  final DateTime savedAt;

  factory SavedItem.fromMap(Map<String, Object?> map) => SavedItem(
    id: map['id']! as String,
    type: map['type']! as String,
    title: map['title']! as String,
    subtitle: map['subtitle']! as String,
    details: map['details']! as String,
    savedAt: DateTime.fromMillisecondsSinceEpoch(map['saved_at']! as int),
  );
}
