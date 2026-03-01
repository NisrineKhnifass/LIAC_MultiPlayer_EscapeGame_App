import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/question.dart';
import '../services/json_service.dart';
import 'dart:typed_data';
import 'package:cloudinary_public/cloudinary_public.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_indicator.dart';
import '../theme/constants.dart';


class AddQuestionPage extends StatefulWidget {
  final int niveau;
  const AddQuestionPage({super.key, this.niveau = 1});
  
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
  
  // Support images + Cloudinary
  QuestionType _typeQuestion = QuestionType.texte;
  IndiceType _typeIndice = IndiceType.texte;
  File? _enonceImage;
  File? _indiceImage;
  Uint8List? _enonceImageBytes;
  Uint8List? _indiceImageBytes;
  
  // URLs Cloudinary
  String? _enonceImageUrl;
  String? _indiceImageUrl;
  bool _uploadingEnonceImage = false;
  bool _uploadingIndiceImage = false;
  bool _isLoading = false;  // ⬅️ De l'équipe
  
  final ImagePicker _picker = ImagePicker();
  
  // Config Cloudinary
  final cloudinary = CloudinaryPublic(
    'dtgbpsuua', 
    'liac_unsigned',
    cache: false,
  );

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
          _enonceImageBytes = bytes;
          _enonceImageUrl = imageUrl;
          _uploadingEnonceImage = false;
          if (!kIsWeb) _enonceImage = File(image.path);
        } else {
          _indiceImageBytes = bytes;
          _indiceImageUrl = imageUrl;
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

      setState(() => _isLoading = true);  // ⬅️ De l'équipe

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
        await JsonService.saveQuestion(question, niveau: widget.niveau);
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Question sauvegardée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);  // ⬅️ Modifié selon l'équipe
      } catch (e) {
        if (!mounted) return;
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
          // ⬇️ Utilise LoadingIndicator de l'équipe
          if (_isLoading || _uploadingEnonceImage || _uploadingIndiceImage)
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
          padding: const EdgeInsets.all(AppConstants.spacingM),  // ⬅️ Constantes de l'équipe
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
            const SizedBox(height: AppConstants.spacingL),
            
            // Énoncé texte - ⬇️ Utilise CustomTextField de l'équipe
            if (_typeQuestion != QuestionType.image)
              CustomTextField(
                controller: _enonceController,
                label: 'Énoncé',
                maxLines: 3,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                enabled: !_isLoading && !_uploadingEnonceImage && !_uploadingIndiceImage,
              ),
            
            if (_typeQuestion != QuestionType.image)
              const SizedBox(height: AppConstants.spacingL),
            
            // Image énoncé
            if (_typeQuestion != QuestionType.texte) ...[
              ElevatedButton.icon(
                onPressed: (_uploadingEnonceImage || _isLoading) ? null : () => _choisirImage(true),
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
              const SizedBox(height: AppConstants.spacingL),
            ],
            
            // Choix - ⬇️ Style de l'équipe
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
                      // ⬇️ CustomTextField de l'équipe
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
            
            // ⬇️ CustomButton de l'équipe
            CustomButton(
              text: 'Ajouter un choix',
              icon: Icons.add,
              onPressed: _isLoading ? null : _ajouterChoix,
              variant: ButtonVariant.secondary,
              fullWidth: true,
            ),
            const SizedBox(height: AppConstants.spacingL),
            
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
            const SizedBox(height: AppConstants.spacingL),
            
            // Indice texte - ⬇️ CustomTextField de l'équipe
            if (_typeIndice != IndiceType.image)
              CustomTextField(
                controller: _indiceController,
                label: 'Indice',
                maxLines: 2,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                enabled: !_isLoading,
              ),
            
            if (_typeIndice != IndiceType.image)
              const SizedBox(height: AppConstants.spacingL),
            
            // Image indice
            if (_typeIndice != IndiceType.texte) ...[
              ElevatedButton.icon(
                onPressed: (_uploadingIndiceImage || _isLoading) ? null : () => _choisirImage(false),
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