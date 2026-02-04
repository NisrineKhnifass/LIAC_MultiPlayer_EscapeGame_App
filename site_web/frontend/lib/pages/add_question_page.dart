import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';

class AddQuestionPage extends StatefulWidget {
  final List<Question> existingQuestions;
  
  const AddQuestionPage({super.key, this.existingQuestions = const []});

  @override
  State<AddQuestionPage> createState() => _AddQuestionPageState();
}

class _AddQuestionPageState extends State<AddQuestionPage> {
  final _formKey = GlobalKey<FormState>();
  final _enonceController = TextEditingController();
  final _indiceController = TextEditingController();
  
  List<TextEditingController> _choixControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  
  int _bonneReponse = 0;

  String _generateId() {
    if (widget.existingQuestions.isEmpty) return 'Q1';
    
    final ids = widget.existingQuestions
        .map((q) => q.id)
        .where((id) => id.startsWith('Q'))
        .map((id) => int.tryParse(id.substring(1)) ?? 0)
        .toList();
    
    final maxId = ids.isEmpty ? 0 : ids.reduce((a, b) => a > b ? a : b);
    return 'Q${maxId + 1}';
  }

  void _ajouterChoix() {
    setState(() {
      _choixControllers.add(TextEditingController());
    });
  }

  void _supprimerChoix(int index) {
    if (_choixControllers.length > 2) {
      setState(() {
        _choixControllers[index].dispose();
        _choixControllers.removeAt(index);
        if (_bonneReponse >= _choixControllers.length) {
          _bonneReponse = _choixControllers.length - 1;
        }
      });
    }
  }

void _sauvegarder() async {
  if (_formKey.currentState!.validate()) {
    final question = Question(
      id: '', // Laisse vide, le serveur va générer
      enonce: _enonceController.text.trim(),
      choix: _choixControllers.map((c) => c.text.trim()).toList(),
      bonneReponse: _bonneReponse,
      indice: _indiceController.text.trim(),
    );

    try {
      await JsonService.saveQuestion(question);
      Navigator.pop(context, question);
    } catch (e) {
      print('Erreur : $e');
    }
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter une question'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _sauvegarder,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Énoncé
            TextFormField(
              controller: _enonceController,
              decoration: const InputDecoration(
                labelText: 'Énoncé',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            
            // Choix
            const Text('Choix de réponses:', 
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            
            ..._choixControllers.asMap().entries.map((entry) {
              int index = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Radio<int>(
                      value: index,
                      groupValue: _bonneReponse,
                      onChanged: (v) => setState(() => _bonneReponse = v!),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: entry.value,
                        decoration: InputDecoration(
                          labelText: 'Choix ${index + 1}',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                      ),
                    ),
                    if (_choixControllers.length > 2)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _supprimerChoix(index),
                      ),
                  ],
                ),
              );
            }).toList(),
            
            ElevatedButton.icon(
              onPressed: _ajouterChoix,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un choix'),
            ),
            const SizedBox(height: 16),
            
            // Indice
            TextFormField(
              controller: _indiceController,
              decoration: const InputDecoration(
                labelText: 'Indice',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
              validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _enonceController.dispose();
    _indiceController.dispose();
    for (var c in _choixControllers) {
      c.dispose();
    }
    super.dispose();
  }
}