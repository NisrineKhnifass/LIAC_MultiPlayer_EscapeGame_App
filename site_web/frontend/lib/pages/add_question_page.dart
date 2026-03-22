import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/question.dart';
import '../services/json_service.dart';
import 'dart:typed_data';
import 'package:cloudinary_public/cloudinary_public.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/loading_indicator.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class AddQuestionPage extends StatefulWidget {
  final int level;
  const AddQuestionPage({super.key, this.level = 1});

  @override
  State<AddQuestionPage> createState() => _AddQuestionPageState();
}

class _AddQuestionPageState extends State<AddQuestionPage> {
  final _formKey            = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _hintController     = TextEditingController();
  final _picker             = ImagePicker();

  List<TextEditingController> _answerControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  int _correctAnswer = 0;

  QuestionType _questionType = QuestionType.text;
  IndiceType   _hintType     = IndiceType.text;

  File?      _questionImage;
  File?      _hintImage;
  Uint8List? _questionImageBytes;
  Uint8List? _hintImageBytes;
  String?    _questionImageUrl;
  String?    _hintImageUrl;

  bool _uploadingQuestionImage = false;
  bool _uploadingHintImage     = false;
  bool _isLoading              = false;

  final _cloudinary = CloudinaryPublic('dtgbpsuua', 'liac_unsigned', cache: false);

  bool get _isBusy => _isLoading || _uploadingQuestionImage || _uploadingHintImage;

  void _addChoice() => setState(() => _answerControllers.add(TextEditingController()));

  void _removeChoice(int index) {
    if (_answerControllers.length <= 2) return;
    setState(() {
      _answerControllers[index].dispose();
      _answerControllers.removeAt(index);
      if (_correctAnswer >= _answerControllers.length) {
        _correctAnswer = _answerControllers.length - 1;
      }
    });
  }

  Future<void> _pickImage(bool forQuestion) async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    setState(() {
      if (forQuestion) _uploadingQuestionImage = true;
      else _uploadingHintImage = true;
    });

    try {
      final bytes    = await file.readAsBytes();
      final response = await _cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(bytes, identifier: file.name, folder: 'liac_escape_game'),
      );
      setState(() {
        if (forQuestion) {
          _questionImageBytes = bytes;
          _questionImageUrl   = response.secureUrl;
          _uploadingQuestionImage = false;
          if (!kIsWeb) _questionImage = File(file.path);
        } else {
          _hintImageBytes = bytes;
          _hintImageUrl   = response.secureUrl;
          _uploadingHintImage = false;
          if (!kIsWeb) _hintImage = File(file.path);
        }
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image uploadée avec succès')),
      );
    } catch (e) {
      setState(() {
        _uploadingQuestionImage = false;
        _uploadingHintImage     = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur upload : $e")));
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_questionType == QuestionType.image && _questionImageUrl == null) {
      _showWarning('Veuillez choisir une image pour la question'); return;
    }
    if (_questionType == QuestionType.textAndImage &&
        (_questionController.text.trim().isEmpty || _questionImageUrl == null)) {
      _showWarning("Veuillez fournir le texte ET l'image de la question"); return;
    }
    if (_hintType == IndiceType.image && _hintImageUrl == null) {
      _showWarning("Veuillez choisir une image pour l'indice"); return;
    }
    if (_hintType == IndiceType.textAndImage &&
        (_hintController.text.trim().isEmpty || _hintImageUrl == null)) {
      _showWarning("Veuillez fournir le texte ET l'image de l'indice"); return;
    }

    setState(() => _isLoading = true);

    final question = Question(
      id: '',
      typeQuestion: _questionType,
      questionText: _questionType != QuestionType.image ? _questionController.text.trim() : null,
      questionImageUrl: _questionImageUrl,
      questionImage: _questionImage,
      choices: _answerControllers.map((c) => c.text.trim()).toList(),
      correctAnswer: _correctAnswer,
      typeIndice: _hintType,
      hintText: _hintType != IndiceType.image ? _hintController.text.trim() : null,
      hintImageUrl: _hintImageUrl,
      hintImage: _hintImage,
    );

    try {
      await JsonService.saveQuestion(question, level: widget.level);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question sauvegardée')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  void _showWarning(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.warning),
    );
  }

  Widget _buildImagePreview(Uint8List? bytes, File? file) {
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Image.memory(bytes, height: 120, fit: BoxFit.cover),
      );
    }
    if (!kIsWeb && file != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Image.file(file, height: 120, fit: BoxFit.cover),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildImageButton({
    required bool uploading,
    required bool hasImage,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: (uploading || _isLoading) ? null : onPressed,
      icon: uploading
          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(hasImage ? Icons.image_search : Icons.image_outlined),
      label: Text(uploading ? 'Upload…' : hasImage ? "Changer l'image" : 'Ajouter une image'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Ajouter une question',
      actions: [
        if (_isBusy)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.spacingM),
            child: LoadingIndicator(size: 20),
          )
        else
          IconButton(icon: const Icon(Icons.save_outlined), onPressed: _save),
      ],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          children: [
            _buildGroupCard(
              icon: Icons.help_outline,
              iconColor: AppColors.level1,
              iconBg: AppColors.level1Bg,
              title: 'Question',
              children: [
                _Dropdown<QuestionType>(
                  label: 'Type de question',
                  value: _questionType,
                  items: const [
                    DropdownMenuItem(value: QuestionType.text,         child: Text('Texte')),
                    DropdownMenuItem(value: QuestionType.image,        child: Text('Image')),
                    DropdownMenuItem(value: QuestionType.textAndImage, child: Text('Texte + Image')),
                  ],
                  onChanged: (v) => setState(() => _questionType = v!),
                ),
                if (_questionType != QuestionType.image) ...[
                  const SizedBox(height: AppConstants.spacingM),
                  AppTextField(
                    controller: _questionController,
                    label: 'Énoncé de la question',
                    maxLines: 3,
                    validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                    enabled: !_isBusy,
                  ),
                ],
                if (_questionType != QuestionType.text) ...[
                  const SizedBox(height: AppConstants.spacingM),
                  _buildImageButton(
                    uploading: _uploadingQuestionImage,
                    hasImage: _questionImageUrl != null,
                    onPressed: () => _pickImage(true),
                  ),
                  const SizedBox(height: AppConstants.spacingS),
                  _buildImagePreview(_questionImageBytes, _questionImage),
                ],
              ],
            ),
            const SizedBox(height: AppConstants.spacingM),
            _buildGroupCard(
              icon: Icons.checklist,
              iconColor: AppColors.success,
              iconBg: AppColors.successBg,
              title: 'Réponses',
              children: [
                ..._answerControllers.asMap().entries.map((entry) {
                  final index = entry.key;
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
                          child: AppTextField(
                            controller: entry.value,
                            label: 'Choix ${index + 1}',
                            validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                            enabled: !_isLoading,
                          ),
                        ),
                        if (_answerControllers.length > 2)
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                            onPressed: _isLoading ? null : () => _removeChoice(index),
                          ),
                      ],
                    ),
                  );
                }),
                AppButton(
                  text: 'Ajouter un choix',
                  icon: Icons.add,
                  onPressed: _isLoading ? null : _addChoice,
                  variant: AppButtonVariant.secondary,
                  fullWidth: true,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingM),
            _buildGroupCard(
              icon: Icons.lightbulb_outline,
              iconColor: AppColors.goldDark,
              iconBg: AppColors.goldLight,
              title: 'Indice',
              children: [
                _Dropdown<IndiceType>(
                  label: "Type d'indice",
                  value: _hintType,
                  items: const [
                    DropdownMenuItem(value: IndiceType.text,         child: Text('Texte')),
                    DropdownMenuItem(value: IndiceType.image,        child: Text('Image')),
                    DropdownMenuItem(value: IndiceType.textAndImage, child: Text('Texte + Image')),
                  ],
                  onChanged: (v) => setState(() => _hintType = v!),
                ),
                if (_hintType != IndiceType.image) ...[
                  const SizedBox(height: AppConstants.spacingM),
                  AppTextField(
                    controller: _hintController,
                    label: "Texte de l'indice",
                    maxLines: 2,
                    validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                    enabled: !_isLoading,
                  ),
                ],
                if (_hintType != IndiceType.text) ...[
                  const SizedBox(height: AppConstants.spacingM),
                  _buildImageButton(
                    uploading: _uploadingHintImage,
                    hasImage: _hintImageUrl != null,
                    onPressed: () => _pickImage(false),
                  ),
                  const SizedBox(height: AppConstants.spacingS),
                  _buildImagePreview(_hintImageBytes, _hintImage),
                ],
              ],
            ),
            const SizedBox(height: AppConstants.spacingXL),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppConstants.radiusS)),
                child: Icon(icon, color: iconColor, size: 14),
              ),
              const SizedBox(width: AppConstants.spacingS),
              Text(title, style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: AppConstants.spacingM),
          const Divider(),
          const SizedBox(height: AppConstants.spacingM),
          ...children,
        ],
      ),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _hintController.dispose();
    for (final c in _answerControllers) c.dispose();
    super.dispose();
  }
}

class _Dropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;

  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
    );
  }
}