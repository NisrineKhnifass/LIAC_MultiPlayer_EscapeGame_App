import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/question.dart';
import '../services/json_service.dart';
import 'dart:typed_data';
import 'package:cloudinary_public/cloudinary_public.dart';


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
  
  // Support images
  QuestionType _typeQuestion = QuestionType.texte;
  IndiceType _typeIndice = IndiceType.texte;
  File? _enonceImage;
  File? _indiceImage;
  Uint8List? _enonceImageBytes;  // ⬅️ AJOUTÉ : Pour preview local
  Uint8List? _indiceImageBytes;  // ⬅️ AJOUTÉ : Pour preview local
  
  // URLs Cloudinary
  String? _enonceImageUrl;
  String? _indiceImageUrl;
  bool _uploadingEnonceImage = false;
  bool _uploadingIndiceImage = false;
  
  final ImagePicker _picker = ImagePicker();
  
  final cloudinary = CloudinaryPublic(
    'dtgbpsuua', 
    'liac_unsigned',
    cache: false,
  );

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

  // Upload vers Cloudinary
  Future<void> _choisirImage(bool pourQuestion) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    try {
      final bytes = await image.readAsBytes();
      final fileName = image.name;

      setState(() {
        if (pourQuestion) {
          _uploadingEnonceImage = true;
        } else {
          _uploadingIndiceImage = true;
        }
      });

      print('📤 Upload de $fileName vers Cloudinary...');

      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(
          bytes,
          identifier: fileName,
          folder: 'liac_escape_game',
        ),
      );

      final imageUrl = response.secureUrl;
      print('✅ Image uploadée: $imageUrl');

      setState(() {
        if (pourQuestion) {
          _enonceImageBytes = bytes; // Pour preview local
          _enonceImageUrl = imageUrl; // URL Cloudinary
          _uploadingEnonceImage = false;
          if (!kIsWeb) _enonceImage = File(image.path);
        } else {
          _indiceImageBytes = bytes; // Pour preview local
          _indiceImageUrl = imageUrl; // URL Cloudinary
          _uploadingIndiceImage = false;
          if (!kIsWeb) _indiceImage = File(image.path);
        }
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Image uploadée avec succès!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('❌ Erreur upload Cloudinary: $e');
      setState(() {
        _uploadingEnonceImage = false;
        _uploadingIndiceImage = false;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erreur upload: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _sauvegarder() async {
    if (_formKey.currentState!.validate()) {
      // Validation des images
      if (_typeQuestion == QuestionType.image && _enonceImageUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez choisir une image pour la question'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      if (_typeQuestion == QuestionType.texteEtImage && 
          (_enonceController.text.trim().isEmpty || _enonceImageUrl == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez fournir le texte ET l\'image de la question'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_typeIndice == IndiceType.image && _indiceImageUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez choisir une image pour l\'indice'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      if (_typeIndice == IndiceType.texteEtImage && 
          (_indiceController.text.trim().isEmpty || _indiceImageUrl == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez fournir le texte ET l\'image de l\'indice'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final question = Question(
        id: '',
        typeQuestion: _typeQuestion,
        enonceTexte: _typeQuestion != QuestionType.image 
            ? _enonceController.text.trim() 
            : null,
        enonceImageUrl: _enonceImageUrl,
        enonceImage: _enonceImage,
        choix: _choixControllers.map((c) => c.text.trim()).toList(),
        bonneReponse: _bonneReponse,
        typeIndice: _typeIndice,
        indiceTexte: _typeIndice != IndiceType.image 
            ? _indiceController.text.trim() 
            : null,
        indiceImageUrl: _indiceImageUrl,
        indiceImage: _indiceImage,
      );

      try {
        await JsonService.saveQuestion(question);
        if (!mounted) return;
        Navigator.pop(context, question);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildImagePreview(Uint8List? bytes, File? file, double height) {
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(bytes, height: height, fit: BoxFit.cover),
      );
    } else if (!kIsWeb && file != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(file, height: height, fit: BoxFit.cover),
      );
    }
    return const SizedBox.shrink();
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
            // Type question
            DropdownButtonFormField<QuestionType>(
              value: _typeQuestion,
              decoration: const InputDecoration(
                labelText: 'Type de question',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: QuestionType.texte, child: Text('Texte')),
                DropdownMenuItem(value: QuestionType.image, child: Text('Image')),
                DropdownMenuItem(value: QuestionType.texteEtImage, child: Text('Texte + Image')),
              ],
              onChanged: (v) => setState(() => _typeQuestion = v!),
            ),
            const SizedBox(height: 16),
            
            // Énoncé texte - ✅ CORRIGÉ
            if (_typeQuestion != QuestionType.image)  // ⬅️ Affiche si PAS image seule
              TextFormField(
                controller: _enonceController,
                decoration: const InputDecoration(
                  labelText: 'Énoncé',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
              ),
            
            if (_typeQuestion != QuestionType.image)
              const SizedBox(height: 16),
            
            // Image énoncé
            if (_typeQuestion != QuestionType.texte) ...[  // ⬅️ Affiche si PAS texte seul
              ElevatedButton.icon(
                onPressed: _uploadingEnonceImage ? null : () => _choisirImage(true),
                icon: _uploadingEnonceImage 
                    ? const SizedBox(
                        width: 16, 
                        height: 16, 
                        child: CircularProgressIndicator(strokeWidth: 2)
                      )
                    : const Icon(Icons.image),
                label: Text(_uploadingEnonceImage
                    ? 'Upload en cours...'
                    : _enonceImageUrl == null 
                        ? 'Ajouter image' 
                        : 'Changer image'),
              ),
              const SizedBox(height: 8),
              _buildImagePreview(_enonceImageBytes, _enonceImage, 120),
              const SizedBox(height: 16),
            ],
            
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
            
            // Type indice
            DropdownButtonFormField<IndiceType>(
              value: _typeIndice,
              decoration: const InputDecoration(
                labelText: 'Type d\'indice',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: IndiceType.texte, child: Text('Texte')),
                DropdownMenuItem(value: IndiceType.image, child: Text('Image')),
                DropdownMenuItem(value: IndiceType.texteEtImage, child: Text('Texte + Image')),
              ],
              onChanged: (v) => setState(() => _typeIndice = v!),
            ),
            const SizedBox(height: 16),
            
            // Indice texte
            if (_typeIndice != IndiceType.image)
              TextFormField(
                controller: _indiceController,
                decoration: const InputDecoration(
                  labelText: 'Indice',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
              ),
            
            if (_typeIndice != IndiceType.image)
              const SizedBox(height: 16),
            
            // Image indice
            if (_typeIndice != IndiceType.texte) ...[
              ElevatedButton.icon(
                onPressed: _uploadingIndiceImage ? null : () => _choisirImage(false),
                icon: _uploadingIndiceImage 
                    ? const SizedBox(
                        width: 16, 
                        height: 16, 
                        child: CircularProgressIndicator(strokeWidth: 2)
                      )
                    : const Icon(Icons.image),
                label: Text(_uploadingIndiceImage
                    ? 'Upload en cours...'
                    : _indiceImageUrl == null 
                        ? 'Ajouter image' 
                        : 'Changer image'),
              ),
              const SizedBox(height: 8),
              _buildImagePreview(_indiceImageBytes, _indiceImage, 100),
            ],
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