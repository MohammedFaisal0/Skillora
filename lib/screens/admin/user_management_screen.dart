import 'package:flutter/material.dart';
import '../../core/animations.dart';
import '../../core/error_handler.dart';
import '../../core/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/progress_service.dart';
import '../../services/points_service.dart';
import '../../models/user.dart';
import '../../database/app_database.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<User> _users = [];
  List<User> _filteredUsers = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _sortBy = 'name'; // name, points, challenges, date

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // جلب المستخدمين من قاعدة البيانات
      final db = await AppDatabase.database;
      final result = await db.query('Users', orderBy: 'username ASC');

      final users = result.map((map) => User.fromMap(map)).toList();

      setState(() {
        _users = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ErrorHandler.handleError(context, e);
      }
    }
  }

  void _filterUsers(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredUsers = _users;
      } else {
        _filteredUsers = _users.where((user) {
          return user.username.toLowerCase().contains(query.toLowerCase()) ||
              user.email.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _sortUsers(String sortBy) {
    setState(() {
      _sortBy = sortBy;
      switch (sortBy) {
        case 'name':
          _filteredUsers.sort((a, b) => a.username.compareTo(b.username));
          break;
        case 'points':
          _filteredUsers.sort(
              (a, b) => (b.totalPoints ?? 0).compareTo(a.totalPoints ?? 0));
          break;
        case 'challenges':
          // يمكن إضافة منطق فرز حسب التحديات المكتملة
          break;
        case 'date':
          // يمكن إضافة منطق فرز حسب تاريخ التسجيل
          break;
      }
    });
  }

  Future<void> _deleteUser(User user) async {
    final confirmed = await ErrorHandler.showConfirmationDialog(
      context,
      'حذف المستخدم',
      'هل أنت متأكد من حذف المستخدم "${user.username}"؟\nلا يمكن التراجع عن هذا الإجراء.',
      confirmText: 'حذف',
      cancelText: 'إلغاء',
    );

    if (confirmed) {
      try {
        // محاكاة حذف المستخدم
        await Future.delayed(const Duration(seconds: 1));

        setState(() {
          _users.remove(user);
          _filteredUsers.remove(user);
        });

        if (mounted) {
          ErrorHandler.showSuccess(context, 'تم حذف المستخدم بنجاح');
        }
      } catch (e) {
        if (mounted) {
          ErrorHandler.handleError(context, e);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المستخدمين'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : AppAnimations.fadeInAnimation(
              child: Column(
                children: [
                  // شريط البحث والفرز
                  _buildSearchAndSortBar(),

                  // إحصائيات سريعة
                  _buildQuickStats(),

                  // قائمة المستخدمين
                  Expanded(
                    child: _filteredUsers.isEmpty
                        ? _buildEmptyState()
                        : _buildUsersList(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSearchAndSortBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // شريط البحث
          AppAnimations.slideInFromTopAnimation(
            child: TextField(
              onChanged: _filterUsers,
              decoration: InputDecoration(
                hintText: 'البحث عن مستخدم...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // أزرار الفرز
          AppAnimations.slideInFromTopAnimation(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSortButton('الاسم', 'name'),
                  const SizedBox(width: 8),
                  _buildSortButton('النقاط', 'points'),
                  const SizedBox(width: 8),
                  _buildSortButton('التحديات', 'challenges'),
                  const SizedBox(width: 8),
                  _buildSortButton('التاريخ', 'date'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortButton(String label, String value) {
    final isSelected = _sortBy == value;

    return GestureDetector(
      onTap: () => _sortUsers(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats() {
    return AppAnimations.staggeredFadeInAnimation(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'إجمالي المستخدمين',
                  '${_users.length}',
                  Icons.people,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'المستخدمين النشطين',
                  '${_users.where((u) => (u.totalPoints ?? 0) > 0).length}',
                  Icons.person,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'متوسط النقاط',
                  '${_users.isEmpty ? 0 : (_users.fold(0, (sum, user) => sum + (user.totalPoints ?? 0)) / _users.length).toStringAsFixed(1)}',
                  Icons.stars,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersList() {
    return AppAnimations.listAnimation(
      children: _filteredUsers.map((user) => _buildUserCard(user)).toList(),
    );
  }

  Widget _buildUserCard(User user) {
    return AppAnimations.cardAnimation(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue.shade100,
            child: Text(
              user.username[0],
              style: const TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(
            user.username,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.email),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.stars, size: 16, color: Colors.orange),
                  const SizedBox(width: 4),
                  Text('${user.totalPoints ?? 0} نقطة'),
                  const SizedBox(width: 16),
                  Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(user.gender ?? 'غير محدد'),
                ],
              ),
            ],
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'view':
                  _viewUserDetails(user);
                  break;
                case 'edit':
                  _editUser(user);
                  break;
                case 'delete':
                  _deleteUser(user);
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'view',
                child: Row(
                  children: [
                    Icon(Icons.visibility, size: 16),
                    SizedBox(width: 8),
                    Text('عرض التفاصيل'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 16),
                    SizedBox(width: 8),
                    Text('تعديل'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 16, color: Colors.red),
                    SizedBox(width: 8),
                    Text('حذف', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'لا يوجد مستخدمين',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'لم يتم العثور على مستخدمين مطابقين للبحث',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _viewUserDetails(User user) {
    // هنا يمكن إضافة شاشة عرض تفاصيل المستخدم
    ErrorHandler.showInfo(context, 'عرض تفاصيل المستخدم: ${user.username}');
  }

  void _editUser(User user) {
    // هنا يمكن إضافة شاشة تعديل المستخدم
    ErrorHandler.showInfo(context, 'تعديل المستخدم: ${user.username}');
  }
}
