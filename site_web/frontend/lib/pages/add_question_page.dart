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
  final int level;
  const AddQuestionPage({super.key, this.level = 1});

  @override
  State<AddQuestionPage> createState() => _AddQuestionPageState();
}

class _AddQuestionPageState extends State<AddQuestionPage> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _hintController = TextEditingController();

  List<TextEditingController> _answerControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  int _correctAnswer = 0;

  QuestionType _questionType = QuestionType.text;
  IndiceType _hintType = IndiceType.text;
  File? _questionImage;
  File? _hintImage;
  Uint8List? _questionImageBytes;
  Uint8List? _hintImageBytes;

  String? _questionImageUrl;
  String? _hintImageUrl;
  bool _uploadingQuestionImage = false;
  bool _uploadingHintImage = false;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  final cloudinary = CloudinaryPublic(
    'dtgbpsuua',
    'liac_unsigned',
    cache: false,
  );

  void _addChoice() {
    setState(() {
      _answerControllers.add(TextEditingController());
    });
  }

  void _removeChoice(int index) {
    if (_answerControllers.length > 2) {
      setState(() {
        _answerControllers[index].dispose();
        _answerControllers.removeAt(index);
        if (_correctAnswer >= _answerControllers.length) {
          _correctAnswer = _answerControllers.length - 1;
        }
      });
    }
  }

  Future<void> _pickImage(bool forQuestion) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    try {
      final bytes = await image.readAsBytes();
      final fileName = image.name;

      setState(() {
        if (forQuestion) {
          _uploadingQuestionImage = true;
        } else {
          _uploadingHintImage = true;
        }
      });

      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(
          bytes,
          identifier: fileName,
          folder: 'liac_escape_game',
        ),
      );

      final imageUrl = response.secureUrl;

      setState(() {
        if (forQuestion) {
          _questionImageBytes = bytes;
          _questionImageUrl = imageUrl;
          _uploadingQuestionImage = false;
          if (!kIsWeb) _questionImage = File(image.path);
        } else {
          _hintImageBytes = bytes;
          _hintImageUrl = imageUrl;
          _uploadingHintImage = false;
          if (!kIsWeb) _hintImage = File(image.path);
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
      setState(() {
        _uploadingQuestionImage = false;
        _uploadingHintImage = false;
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

  void _save() async {
    if (_formKey.currentState!.validate()) {
      if (_questionType == QuestionType.image && _questionImageUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez choisir une image pour la question'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_questionType == QuestionType.textAndImage &&
          (_questionController.text.trim().isEmpty || _questionImageUrl == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Veuillez fournir le texte ET l'image de la question"),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_hintType == IndiceType.image && _hintImageUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Veuillez choisir une image pour l'indice"),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_hintType == IndiceType.textAndImage &&
          (_hintController.text.trim().isEmpty || _hintImageUrl == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Veuillez fournir le texte ET l'image de l'indice"),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      final question = Question(
        id: '',
        typeQuestion: _questionType,
        questionText: _questionType != QuestionType.image
            ? _questionController.text.trim()
            : null,
        questionImageUrl: _questionImageUrl,
        questionImage: _questionImage,
        choices: _answerControllers.map((c) => c.text.trim()).toList(),
        correctAnswer: _correctAnswer,
        typeIndice: _hintType,
        hintText: _hintType != IndiceType.image
            ? _hintController.text.trim()
            : null,
        hintImageUrl: _hintImageUrl,
        hintImage: _hintImage,
      );

      try {
        await JsonService.saveQuestion(question, level: widget.level);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Question sauvegardée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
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
          if (_isLoading || _uploadingQuestionImage || _uploadingHintImage)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LoadingIndicator(size: 20),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _save,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          children: [
            DropdownButtonFormField<QuestionType>(
              value: _questionType,
              decoration: const InputDecoration(
                labelText: 'Type de question',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: QuestionType.text, child: Text('Texte')),
                DropdownMenuItem(value: QuestionType.image, child: Text('Image')),
                DropdownMenuItem(value: QuestionType.textAndImage, child: Text('Texte + Image')),
              ],
              onChanged: (v) => setState(() => _questionType = v!),
            ),
            const SizedBox(height: AppConstants.spacingL),

            if (_questionType != QuestionType.image)
              CustomTextField(
                controller: _questionController,
                label: 'Énoncé',
                maxLines: 3,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                enabled: !_isLoading && !_uploadingQuestionImage && !_uploadingHintImage,
              ),

            if (_questionType != QuestionType.image)
              const SizedBox(height: AppConstants.spacingL),

            if (_questionType != QuestionType.text) ...[
              ElevatedButton.icon(
                onPressed: (_uploadingQuestionImage || _isLoading) ? null : () => _pickImage(true),
                icon: _uploadingQuestionImage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)
                      )
                    : const Icon(Icons.image),
                label: Text(_uploadingQuestionImage
                    ? 'Upload en cours...'
                    : _questionImageUrl == null
                        ? 'Ajouter image'
                        : 'Changer image'),
              ),
              const SizedBox(height: 8),
              _buildImagePreview(_questionImageBytes, _questionImage, 120),
              const SizedBox(height: AppConstants.spacingL),
            ],

            const Text(
              'Choix de réponses',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppConstants.spacingM),

            ..._answerControllers.asMap().entries.map((entry) {
              int index = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
                child: Row(
                  children: [
                    Radio<int>(
                      value: index,
                      groupValue: _correctAnswer,
                      onChanged: _isLoading ? null : (v) => setState(() => _correctAnswer = v!),
                    ),
                    Expanded(
                      child: CustomTextField(
                        controller: entry.value,
                        label: 'Choix ${index + 1}',
                        validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                        enabled: !_isLoading,
                      ),
                    ),
                    if (_answerControllers.length > 2)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: _isLoading ? null : () => _removeChoice(index),
                      ),
                  ],
                ),
              );
            }).toList(),

            CustomButton(
              text: 'Ajouter un choix',
              icon: Icons.add,
              onPressed: _isLoading ? null : _addChoice,
              variant: ButtonVariant.secondary,
              fullWidth: true,
            ),
            const SizedBox(height: AppConstants.spacingL),

            DropdownButtonFormField<IndiceType>(
              value: _hintType,
              decoration: const InputDecoration(
                labelText: "Type d'indice",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: IndiceType.text, child: Text('Texte')),
                DropdownMenuItem(value: IndiceType.image, child: Text('Image')),
                DropdownMenuItem(value: IndiceType.textAndImage, child: Text('Texte + Image')),
              ],
              onChanged: (v) => setState(() => _hintType = v!),
            ),
            const SizedBox(height: AppConstants.spacingL),

            if (_hintType != IndiceType.image)
              CustomTextField(
                controller: _hintController,
                label: 'Indice',
                maxLines: 2,
                validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                enabled: !_isLoading,
              ),

            if (_hintType != IndiceType.image)
              const SizedBox(height: AppConstants.spacingL),

            if (_hintType != IndiceType.text) ...[
              ElevatedButton.icon(
                onPressed: (_uploadingHintImage || _isLoading) ? null : () => _pickImage(false),
                icon: _uploadingHintImage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)
                      )
                    : const Icon(Icons.image),
                label: Text(_uploadingHintImage
                    ? 'Upload en cours...'
                    : _hintImageUrl == null
                        ? 'Ajouter image'
                        : 'Changer image'),
              ),
              const SizedBox(height: 8),
              _buildImagePreview(_hintImageBytes, _hintImage, 100),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _hintController.dispose();
    for (var c in _answerControllers) {
      c.dispose();
    }
    super.dispose();
  }
}
