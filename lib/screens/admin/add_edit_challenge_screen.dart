import 'package:flutter/material.dart';
import '../../services/challenge_service.dart';
import '../../services/skill_service.dart';
import '../../core/error_handler.dart';
import '../../core/animations.dart';
import '../../models/challenge.dart';
import '../../models/skill.dart';

class AddEditChallengeScreen extends StatefulWidget {
  final Challenge? challenge; // إذا كان موجود، فهذا تعديل
  final Function()? onChallengeAdded; // callback عند إضافة التحدي

  const AddEditChallengeScreen({
    super.key,
    this.challenge,
    this.onChallengeAdded,
  });

  @override
  State<AddEditChallengeScreen> createState() => _AddEditChallengeScreenState();
}

class _AddEditChallengeScreenState extends State<AddEditChallengeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  List<Skill> _skills = [];
  Skill? _selectedSkill;
  bool _isLoading = false;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.challenge != null;
    _loadSkills();
    if (_isEditMode) {
      _titleController.text = widget.challenge!.title;
      _descriptionController.text = widget.challenge!.description;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadSkills() async {
    try {
      final skills = await SkillService.getAllSkills();
      setState(() {
        _skills = skills;
        if (_isEditMode && widget.challenge != null) {
          _selectedSkill = skills.firstWhere(
            (skill) => skill.skillId == widget.challenge!.skillId,
            orElse: () => skills.first,
          );
        } else if (skills.isNotEmpty) {
          _selectedSkill = skills.first;
        }
      });
    } catch (e) {
      if (mounted) {
        ErrorHandler.handleError(context, e);
      }
    }
  }

  Future<void> _saveChallenge() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSkill == null) {
      ErrorHandler.showWarning(context, 'يرجى اختيار المهارة');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (_isEditMode) {
        // تحديث التحدي الموجود
        await ChallengeService.updateChallenge(
          challengeId: widget.challenge!.challengeId!,
          skillId: _selectedSkill!.skillId!,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          date: widget.challenge!.date, // الاحتفاظ بالتاريخ الأصلي
        );
      } else {
        // إضافة تحدي جديد
        await ChallengeService.addChallenge(
          skillId: _selectedSkill!.skillId!,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          date: DateTime.now().toIso8601String(),
        );
      }

      if (mounted) {
        ErrorHandler.showSuccess(context,
            _isEditMode ? 'تم تحديث التحدي بنجاح' : 'تم إضافة التحدي بنجاح');

        if (widget.onChallengeAdded != null) {
          widget.onChallengeAdded!();
        }

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.handleError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'تعديل التحدي' : 'إضافة تحدي جديد',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.purple.shade600,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple.shade100,
              Colors.pink.shade100,
              Colors.blue.shade100,
            ],
          ),
        ),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // أيقونة التحدي
                  AppAnimations.scaleInAnimation(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            Colors.purple.shade400,
                            Colors.purple.shade600
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purple.shade100.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.assignment,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // رسالة توضيحية
                  AppAnimations.slideInFromTopAnimation(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.purple.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info, color: Colors.purple.shade600),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isEditMode
                                  ? 'قم بتعديل بيانات التحدي'
                                  : 'أدخل بيانات التحدي الجديد',
                              style: TextStyle(
                                color: Colors.purple.shade700,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // حقول الإدخال
                  AppAnimations.staggeredFadeInAnimation(
                    children: [
                      _buildSkillSelector(),
                      const SizedBox(height: 20),
                      _buildTextField(
                        controller: _titleController,
                        label: 'عنوان التحدي',
                        icon: Icons.title,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال عنوان التحدي';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'وصف التحدي',
                        icon: Icons.description,
                        maxLines: 4,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال وصف التحدي';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30),
                      _buildSaveButton(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillSelector() {
    return AppAnimations.cardAnimation(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.shade100.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: DropdownButtonFormField<Skill>(
          value: _selectedSkill,
          decoration: InputDecoration(
            labelText: 'المهارة',
            labelStyle: TextStyle(
              color: Colors.purple.shade600,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: Icon(Icons.school, color: Colors.purple.shade600),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade600, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          items: _skills.map((skill) {
            return DropdownMenuItem<Skill>(
              value: skill,
              child: Text(
                skill.name,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 16),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedSkill = value;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'يرجى اختيار المهارة';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return AppAnimations.cardAnimation(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.shade100.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          textAlign: TextAlign.right,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(
              color: Colors.purple.shade600,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: Icon(icon, color: Colors.purple.shade600),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.purple.shade600, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return AppAnimations.buttonAnimation(
      onPressed: !_isLoading ? _saveChallenge : () {},
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade400, Colors.purple.shade600],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.shade100.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isEditMode ? Icons.save : Icons.add,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isEditMode ? 'حفظ التعديلات' : 'إضافة التحدي',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
