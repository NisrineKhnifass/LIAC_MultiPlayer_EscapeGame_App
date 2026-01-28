import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/question.dart';

class QuestionLoader {
  static Future<List<Question>> load() async {
    final data = await rootBundle.loadString('assets/Question.json'); // <- ici
    final List jsonList = jsonDecode(data);
    return jsonList.map((e) => Question.fromJson(e)).toList();
  }
}
