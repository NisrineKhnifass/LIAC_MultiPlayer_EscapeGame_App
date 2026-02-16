import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_indicator.dart';
import '../theme/constants.dart';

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
        id: '',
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
          Navigator.pop(context, true);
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LoadingIndicator(size: 20),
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
          padding: const EdgeInsets.all(AppConstants.spacingM),
          children: [
            CustomTextField(
              controller: _enonceController,
              label: 'Énoncé',
              maxLines: 3,
              validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
              enabled: !_isLoading,
            ),
            const SizedBox(height: AppConstants.spacingL),
            
            const Text(
              'Choix de réponses',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppConstants.spacingM),
            
            ..._choixControllers.asMap().entries.map((entry) {
              int index = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
                child: Row(
                  children: [
                    Radio<int>(
                      value: index,
                      groupValue: _bonneReponse,
                      onChanged: _isLoading ? null : (v) => setState(() => _bonneReponse = v!),
                    ),
                    Expanded(
                      child: CustomTextField(
                        controller: entry.value,
                        label: 'Choix ${index + 1}',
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
            
            CustomButton(
              text: 'Ajouter un choix',
              icon: Icons.add,
              onPressed: _isLoading ? null : _ajouterChoix,
              variant: ButtonVariant.secondary,
              fullWidth: true,
            ),
            const SizedBox(height: AppConstants.spacingL),
            
            CustomTextField(
              controller: _indiceController,
              label: 'Indice',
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