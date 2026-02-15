import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';

class AddQuestionPage extends StatefulWidget {
  const AddQuestionPage({super.key});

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
  bool _isLoading = false;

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
      setState(() => _isLoading = true);

      final question = Question(
        id: '', // Le serveur génère l'ID
        enonce: _enonceController.text.trim(),
        choix: _choixControllers.map((c) => c.text.trim()).toList(),
        bonneReponse: _bonneReponse,
        indice: _indiceController.text.trim(),
      );

      try {
        await JsonService.saveQuestion(question);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Question sauvegardée avec succès'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // true = succès
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur : $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter une question'),
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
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
              enabled: !_isLoading,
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
                      onChanged: _isLoading ? null : (v) => setState(() => _bonneReponse = v!),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: entry.value,
                        decoration: InputDecoration(
                          labelText: 'Choix ${index + 1}',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                        enabled: !_isLoading,
                      ),
                    ),
                    if (_choixControllers.length > 2)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: _isLoading ? null : () => _supprimerChoix(index),
                      ),
                  ],
                ),
              );
            }).toList(),
            
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _ajouterChoix,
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
              enabled: !_isLoading,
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