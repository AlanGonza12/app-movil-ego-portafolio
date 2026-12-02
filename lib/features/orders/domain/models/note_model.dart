import 'dart:convert';
import 'dart:math';

class NoteModel {
  final String id;
  final String text;
  final String author;
  final DateTime date;

  NoteModel({
    String? id,
    required this.text,
    required this.author,
    required this.date,
  }) : id = id ?? '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'author': author,
      'date': date.toIso8601String(),
    };
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      author: map['author'] ?? '',
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
    );
  }

  String toJson() => json.encode(toMap());

  factory NoteModel.fromJson(String source) => NoteModel.fromMap(json.decode(source));
}
