import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../core/error_handler.dart';
import '../../core/animations.dart';
import '../../database/app_database.dart';

class AddEditUserScreen extends StatefulWidget {
  final Map<String, dynamic>? userData; // إذا كان موجود، فهذا تعديل
  final Function()? onUserAdded; // callback عند إضافة المستخدم

  const AddEditUserScreen({
    super.key,
    this.userData,
    this.onUserAdded,
  });

  @override
  State<AddEditUserScreen> createState() => _AddEditUserScreenState();
}

class _AddEditUserScreenState extends State<AddEditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ageController = TextEditingController();

  String _selectedGender = 'ذكر';
  bool _isAdmin = false;
  bool _isLoading = false;
  bool _isEditMode = false;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.userData != null;
    if (_isEditMode) {
      _usernameController.text = widget.userData!['username'] ?? '';
      _emailController.text = widget.userData!['email'] ?? '';
      _ageController.text = widget.userData!['age']?.toString() ?? '';
      _selectedGender = widget.userData!['gender'] ?? 'ذكر';
      _isAdmin = widget.userData!['is_admin'] ?? false;
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final db = await AppDatabase.database;

      if (_isEditMode) {
        // تحديث المستخدم الموجود
        await db.update(
          'Users',
          {
            'username': _usernameController.text.trim(),
            'email': _emailController.text.trim(),
            'age': int.tryParse(_ageController.text) ?? 0,
            'gender': _selectedGender,
          },
          where: 'user_id = ?',
          whereArgs: [widget.userData!['user_id']],
        );

        // تحديث حالة الأدمن إذا تغيرت
        final currentAdminStatus = widget.userData!['is_admin'] ?? false;
        if (_isAdmin != currentAdminStatus) {
          if (_isAdmin) {
            // إضافة كأدمن
            await db.insert('Admins', {
              'user_id': widget.userData!['user_id'],
              'username': _usernameController.text.trim(),
              'email': _emailController.text.trim(),
              'password': widget.userData!['password'],
            });
          } else {
            // حذف من الأدمن
            await db.delete(
              'Admins',
              where: 'user_id = ?',
              whereArgs: [widget.userData!['user_id']],
            );
          }
        }
      } else {
        // إضافة مستخدم جديد
        final userId = await db.insert('Users', {
          'username': _usernameController.text.trim(),
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'age': int.tryParse(_ageController.text) ?? 0,
          'gender': _selectedGender,
          'total_points': 0,
        });

        if (_isAdmin) {
          // إضافة كأدمن
          await db.insert('Admins', {
            'user_id': userId,
            'username': _usernameController.text.trim(),
            'email': _emailController.text.trim(),
            'password': _passwordController.text,
          });
        }
      }

      if (mounted) {
        ErrorHandler.showSuccess(
            context,
            _isEditMode
                ? 'تم تحديث المستخدم بنجاح'
                : 'تم إضافة المستخدم بنجاح');

        if (widget.onUserAdded != null) {
          widget.onUserAdded!();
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
          _isEditMode ? 'تعديل المستخدم' : 'إضافة مستخدم جديد',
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

                  // صورة المستخدم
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
                        Icons.person_add,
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
                                  ? 'قم بتعديل بيانات المستخدم'
                                  : 'أدخل بيانات المستخدم الجديد',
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
                      _buildTextField(
                        controller: _usernameController,
                        label: 'اسم المستخدم',
                        icon: Icons.person,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال اسم المستخدم';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        controller: _emailController,
                        label: 'البريد الإلكتروني',
                        icon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال البريد الإلكتروني';
                          }
                          if (!value.contains('@')) {
                            return 'يرجى إدخال بريد إلكتروني صحيح';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      if (!_isEditMode) ...[
                        _buildPasswordField(),
                        const SizedBox(height: 20),
                      ],
                      _buildTextField(
                        controller: _ageController,
                        label: 'العمر',
                        icon: Icons.cake,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال العمر';
                          }
                          final age = int.tryParse(value);
                          if (age == null || age < 10 || age > 100) {
                            return 'يرجى إدخال عمر صحيح';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildGenderSelector(),
                      const SizedBox(height: 20),
                      _buildAdminSelector(),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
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
          keyboardType: keyboardType,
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

  Widget _buildPasswordField() {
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
          controller: _passwordController,
          obscureText: !_showPassword,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            labelText: 'كلمة المرور',
            labelStyle: TextStyle(
              color: Colors.purple.shade600,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: Icon(Icons.lock, color: Colors.purple.shade600),
            suffixIcon: IconButton(
              icon: Icon(
                _showPassword ? Icons.visibility : Icons.visibility_off,
                color: Colors.purple.shade600,
              ),
              onPressed: () {
                setState(() {
                  _showPassword = !_showPassword;
                });
              },
            ),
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
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'يرجى إدخال كلمة المرور';
            }
            if (value.length < 6) {
              return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildGenderSelector() {
    return AppAnimations.cardAnimation(
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'الجنس',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.people,
                          color: Colors.purple.shade600, size: 20),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildGenderOption(
                    'أنثى',
                    'أنثى',
                    Icons.female,
                    Colors.pink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildGenderOption(
                    'ذكر',
                    'ذكر',
                    Icons.male,
                    Colors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderOption(
      String label, String value, IconData icon, Color color) {
    final isSelected = _selectedGender == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGender = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminSelector() {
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
        child: SwitchListTile(
          title: Row(
            children: [
              Icon(
                _isAdmin ? Icons.admin_panel_settings : Icons.person,
                color: _isAdmin ? Colors.orange.shade600 : Colors.blue.shade600,
              ),
              const SizedBox(width: 12),
              Text(
                _isAdmin ? 'حساب إداري' : 'حساب عادي',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color:
                      _isAdmin ? Colors.orange.shade700 : Colors.blue.shade700,
                ),
              ),
            ],
          ),
          subtitle: Text(
            _isAdmin
                ? 'يمكنه الوصول لجميع ميزات الإدارة'
                : 'مستخدم عادي مع صلاحيات محدودة',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
          value: _isAdmin,
          onChanged: (value) {
            setState(() {
              _isAdmin = value;
            });
          },
          activeColor: Colors.orange.shade400,
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return AppAnimations.buttonAnimation(
      onPressed: !_isLoading ? _saveUser : () {},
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
                      _isEditMode ? 'حفظ التعديلات' : 'إضافة المستخدم',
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
