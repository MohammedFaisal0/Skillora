import 'package:flutter/material.dart';
import '../../services/skill_service.dart';
import '../../services/challenge_service.dart';
import '../../services/progress_service.dart';
import '../../services/points_service.dart';
import '../../models/skill.dart';
import '../../models/challenge.dart';
import '../../models/user.dart';
import '../../database/app_database.dart';
import '../../services/auth_service.dart';
import 'add_edit_skill_screen.dart';
import 'add_edit_challenge_screen.dart';
import 'add_edit_user_screen.dart';
import 'user_management_screen.dart';
import '../auth/login_screen.dart';
import '../about/about_app_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final String adminName;
  final String? currentUserEmail;
  const AdminDashboardScreen(
      {super.key, required this.adminName, this.currentUserEmail});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<Skill> _skills = [];
  List<Challenge> _challenges = [];
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _topUsers = [];
  List<Map<String, dynamic>> _recentActivities = [];
  List<User> _users = [];
  List<Map<String, dynamic>> _allUsers = []; // جميع المستخدمين مع نوع الحساب
  String _userSearchQuery = '';
  String _currentUserEmail = ''; // بريد المستخدم الحالي
  bool _isLoading = true;
  int _selectedIndex = 0;
  int _previousIndex = 0; // حفظ الصفحة السابقة
  bool _isSidebarOpen = false;

  @override
  void initState() {
    super.initState();
    _currentUserEmail = widget.currentUserEmail ?? '';
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final skills = await SkillService.getAllSkills();
      final challenges = await ChallengeService.getAllChallenges();
      final topUsers = await PointsService.getTopUsers(limit: 5);
      final recentActivities = await ProgressService.getRecentActivities();

      // تحميل جميع المستخدمين مع معلومات الأدمن
      final db = await AppDatabase.database;
      final usersResult = await db.query('Users', orderBy: 'username ASC');
      final users = usersResult.map((map) => User.fromMap(map)).toList();

      // جلب معلومات الأدمن
      final adminsResult = await db.query('Admins');
      final adminEmails =
          adminsResult.map((admin) => admin['email'] as String).toList();

      // دمج المستخدمين مع معلومات نوع الحساب
      final allUsers = usersResult.map((user) {
        final isAdmin = adminEmails.contains(user['email']);
        return {
          ...user,
          'is_admin': isAdmin,
          'account_type': isAdmin ? 'أدمن' : 'مستخدم عادي',
        };
      }).toList();

      // جلب إحصائيات شاملة لجميع المستخدمين
      final stats = await _getOverallStats();

      setState(() {
        _skills = skills;
        _challenges = challenges;
        _stats = stats;
        _topUsers = topUsers;
        _recentActivities = recentActivities;
        _users = users;
        _allUsers = allUsers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تحميل البيانات: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // جلب إحصائيات شاملة لجميع المستخدمين
  Future<Map<String, dynamic>> _getOverallStats() async {
    final db = await AppDatabase.database;

    try {
      // إجمالي المستخدمين
      final totalUsersResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM Users');
      final totalUsers = totalUsersResult.first['count'] as int;

      // المستخدمين النشطين (الذين أكملوا تحديات)
      final activeUsersResult = await db.rawQuery('''
        SELECT COUNT(DISTINCT user_id) as count 
        FROM UserChallenges
      ''');
      final activeUsers = activeUsersResult.first['count'] as int;

      // التحديات المكتملة
      final completedChallengesResult = await db.rawQuery('''
        SELECT COUNT(*) as count 
        FROM UserChallenges
      ''');
      final completedChallenges =
          completedChallengesResult.first['count'] as int;

      return {
        'totalUsers': totalUsers,
        'activeUsers': activeUsers,
        'completedChallenges': completedChallenges,
      };
    } catch (e) {
      return {
        'totalUsers': 0,
        'activeUsers': 0,
        'completedChallenges': 0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.pink.shade100,
              Colors.purple.shade100,
              Colors.blue.shade100,
            ],
          ),
        ),
        child: Stack(
          children: [
            // المحتوى الرئيسي
            SafeArea(
              child: Column(
                children: [
                  // شريط العنوان
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        // زر العودة (يظهر فقط إذا لم نكن في الصفحة الرئيسية)
                        if (_selectedIndex != 0)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      Colors.purple.shade100.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: _goBack,
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Icon(
                                    Icons.arrow_back,
                                    color: Colors.purple.shade600,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // عنصر فارغ ليبقى العنوان في المنتصف
                        SizedBox(width: _selectedIndex != 0 ? 12 : 40),
                        // العنوان في المنتصف
                        Expanded(
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder:
                                  (Widget child, Animation<double> animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.3),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                          child: Text(
                                _getPageTitle(),
                                key: ValueKey(_selectedIndex),
                            style: TextStyle(
                                  fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple.shade700,
                            ),
                                textAlign: TextAlign.center,
                          ),
                        ),
                          ),
                        ),
                        // أيقونة السايد بار في اليمين
                        Container(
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
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  _isSidebarOpen = !_isSidebarOpen;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Icon(
                                  Icons.menu,
                                  color: Colors.purple.shade600,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // المحتوى
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.purple),
                            ),
                          )
                        : _buildContent(),
                  ),
                ],
              ),
            ),

            // طبقة التلاشي للخلفية
            if (_isSidebarOpen)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isSidebarOpen = false;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    color: Colors.black.withOpacity(_isSidebarOpen ? 0.3 : 0.0),
                  ),
                ),
              ),
            // السايد بار
            if (_isSidebarOpen)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                child: _buildSidebar(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(-5, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            // رأس السايد بار
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.shade400,
                    Colors.pink.shade400,
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.adminName.isNotEmpty ? widget.adminName : 'المسؤول',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'لوحة تحكم المسؤول',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // قائمة التنقل
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  _buildSidebarItem('الرئيسية', Icons.dashboard, 0),
                  _buildSidebarItem('إدارة المهارات', Icons.school, 1),
                  _buildSidebarItem('إدارة التحديات', Icons.assignment, 2),
                  _buildSidebarItem('إحصائيات المستخدمين', Icons.analytics, 3),
                  _buildSidebarItem('إدارة المستخدمين', Icons.people, 4),
                  _buildSidebarItem('حول التطبيق', Icons.info, 5),
                  const Divider(height: 32, thickness: 1),
                  _buildSidebarItem('تسجيل الخروج', Icons.logout, 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarItem(String title, IconData icon, int index) {
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? Colors.purple.shade100 : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        trailing: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          child: Icon(
          icon,
          color: isSelected ? Colors.purple.shade600 : Colors.grey[600],
            size: isSelected ? 24 : 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.purple.shade700 : Colors.grey[800],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 15,
          ),
          textAlign: TextAlign.right,
        ),
        onTap: () {
          if (index == 6) {
            _logout();
          } else {
            setState(() {
              _previousIndex = _selectedIndex; // حفظ الصفحة الحالية
              _selectedIndex = index;
            });
            // إغلاق السايد بار بعد تأخير قصير للانتقال السلس
            Future.delayed(const Duration(milliseconds: 200), () {
              if (mounted) {
                setState(() {
              _isSidebarOpen = false;
                });
              }
            });
          }
        },
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'تسجيل الخروج',
            textAlign: TextAlign.right,
          ),
          content: const Text(
            'هل أنت متأكد من تسجيل الخروج؟',
            textAlign: TextAlign.right,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        const LoginScreen(),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                    transitionDuration: const Duration(milliseconds: 300),
                  ),
                );
              },
              child: const Text('تأكيد'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeIn,
      switchOutCurve: Curves.easeOut,
      child: _getCurrentWidget(),
    );
  }

  Widget _getCurrentWidget() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return _buildSkillsManagement();
      case 2:
        return _buildChallengesManagement();
      case 3:
        return _buildUserStats();
      case 4:
        return _buildUserManagement();
      case 5:
        return _buildAboutApp();
      default:
        return _buildDashboard();
    }
  }

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'لوحة التحكم الرئيسية';
      case 1:
        return 'إدارة المهارات';
      case 2:
        return 'إدارة التحديات';
      case 3:
        return 'إحصائيات المستخدمين';
      case 4:
        return 'إدارة المستخدمين';
      case 5:
        return 'حول التطبيق';
      default:
        return 'لوحة التحكم الرئيسية';
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString == 'now') {
      return 'الآن';
    }

    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'الآن';
      } else if (difference.inMinutes < 60) {
        return 'منذ ${difference.inMinutes} دقيقة';
      } else if (difference.inHours < 24) {
        return 'منذ ${difference.inHours} ساعة';
      } else if (difference.inDays < 7) {
        return 'منذ ${difference.inDays} يوم';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return 'الآن';
    }
  }

  void _goBack() {
    setState(() {
      _selectedIndex = _previousIndex;
    });
  }

  Widget _buildDashboard() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'إجمالي المهارات',
                  '${_skills.length}',
                  Icons.school,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'إجمالي التحديات',
                  '${_challenges.length}',
                  Icons.assignment,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'المستخدمين النشطين',
                  '${_stats['activeUsers'] ?? 0}',
                  Icons.people,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'آخر النشاطات',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.purple.shade700,
            ),
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.shade100.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_recentActivities.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'لا توجد نشاطات حديثة',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ..._recentActivities.map((activity) => _buildActivityItem(
                          activity['display_text'] ?? 'نشاط جديد',
                          _formatDate(activity['completion_date']),
                          activity['icon'] == 'challenge'
                              ? Icons.check_circle
                              : Icons.person_add,
                        )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // أزرار التنقل السريع
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  'إدارة التحديات',
                  Icons.assignment,
                  Colors.blue,
                  () {
                    setState(() {
                      _previousIndex = _selectedIndex;
                      _selectedIndex = 2;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  'المهام',
                  Icons.task,
                  Colors.green,
                  () {
                    setState(() {
                      _previousIndex = _selectedIndex;
                      _selectedIndex = 1;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  'المستخدمين',
                  Icons.people,
                  Colors.orange,
                  () {
                    setState(() {
                      _previousIndex = _selectedIndex;
                      _selectedIndex = 4;
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade100.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.purple.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(String title, String time, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.right,
                ),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, color: Colors.purple.shade600, size: 20),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillsManagement() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade400, Colors.pink.shade400],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddEditSkillScreen(
                            onSkillAdded: () {
                              _loadData(); // إعادة تحميل البيانات
                            },
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'إضافة مهارة',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.shade100.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _skills.length,
                itemBuilder: (context, index) {
                  final skill = _skills[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red.shade600),
                          onPressed: () async {
                            // تأكيد الحذف
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('تأكيد الحذف'),
                                content: Text(
                                    'هل أنت متأكد من حذف المهارة "${skill.name}"؟'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('إلغاء'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    style: TextButton.styleFrom(
                                        foregroundColor: Colors.red),
                                    child: const Text('حذف'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              try {
                                await SkillService.deleteSkill(skill.skillId!);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تم حذف المهارة بنجاح'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                  _loadData(); // إعادة تحميل البيانات
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('خطأ في حذف المهارة: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            }
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.edit, color: Colors.purple.shade600),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddEditSkillScreen(
                                  skill: skill,
                                  onSkillAdded: () {
                                    _loadData(); // إعادة تحميل البيانات
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                skill.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.purple.shade700,
                                ),
                                textAlign: TextAlign.right,
                              ),
                              if (skill.description != null)
                                Text(
                                  skill.description!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.school, color: Colors.purple.shade600),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengesManagement() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade400, Colors.pink.shade400],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddEditChallengeScreen(
                            onChallengeAdded: () {
                              _loadData(); // إعادة تحميل البيانات
                            },
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'إضافة تحديث',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.shade100.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _challenges.length,
                itemBuilder: (context, index) {
                  final challenge = _challenges[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.delete,
                                  color: Colors.red.shade600),
                              onPressed: () async {
                                // تأكيد الحذف
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('تأكيد الحذف'),
                                    content: Text(
                                        'هل أنت متأكد من حذف التحدي "${challenge.title}"؟'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('إلغاء'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        style: TextButton.styleFrom(
                                            foregroundColor: Colors.red),
                                        child: const Text('حذف'),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirmed == true) {
                                  try {
                                    await ChallengeService.deleteChallenge(
                                        challenge.challengeId!);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('تم حذف التحدي بنجاح'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                      _loadData(); // إعادة تحميل البيانات
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content:
                                              Text('خطأ في حذف التحدي: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                            ),
                            IconButton(
                              icon: Icon(Icons.edit,
                                  color: Colors.purple.shade600),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        AddEditChallengeScreen(
                                      challenge: challenge,
                                      onChallengeAdded: () {
                                        _loadData(); // إعادة تحميل البيانات
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                            Expanded(
                              child: Text(
                                challenge.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.purple.shade700,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.assignment,
                                color: Colors.purple.shade600),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          challenge.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.right,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'التاريخ: ${challenge.date}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.purple.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserStats() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'إجمالي المستخدمين',
                  '${_stats['totalUsers'] ?? 0}',
                  Icons.people,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'المستخدمين النشطين',
                  '${_stats['activeUsers'] ?? 0}',
                  Icons.person_add,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'التحديات المكتملة',
                  '${_stats['completedChallenges'] ?? 0}',
                  Icons.check_circle,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
          Text(
            'أفضل المستخدمين',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.purple.shade700,
            ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.shade100.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // سيتم ملء هذه القائمة بالمستخدمين الحقيقيين من قاعدة البيانات
                  if (_topUsers.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'لا يوجد مستخدمين بعد',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ),
                    )
                  else
                    ..._topUsers.map((user) => _buildUserItem(
                          user['username'] ?? 'مستخدم',
                          '${user['total_points'] ?? 0} نقطة',
                          _topUsers.indexOf(user) + 1,
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserItem(String name, String points, int rank) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, color: Colors.orange.shade600),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.right,
                ),
                Text(
                  points,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.purple.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserManagement() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          // شريط البحث مع زر إضافة المستخدم
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade400, Colors.pink.shade400],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.shade200,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddEditUserScreen(
                            onUserAdded: () {
                              _loadData(); // إعادة تحميل البيانات
                            },
                          ),
                        ),
                      );
                    },
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_add, color: Colors.white, size: 20),
                          SizedBox(width: 8),
          Text(
                            'إضافة مستخدم',
            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.shade100.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _userSearchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'البحث عن مستخدم...',
                      prefixIcon:
                          Icon(Icons.search, color: Colors.purple.shade600),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // قائمة المستخدمين
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.shade100.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_users.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'لا يوجد مستخدمين',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ..._allUsers.where((userData) {
                      if (_userSearchQuery.isEmpty) return true;
                      final user = User.fromMap(userData);
                      return user.username
                              .toLowerCase()
                              .contains(_userSearchQuery.toLowerCase()) ||
                          user.email
                              .toLowerCase()
                              .contains(_userSearchQuery.toLowerCase());
                    }).map((userData) => _buildUserManagementItem(userData)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutApp() {
    return const AboutAppScreen();
  }

  Widget _buildUserManagementItem(Map<String, dynamic> userData) {
    final user = User.fromMap(userData);
    final isAdmin = userData['is_admin'] ?? false;
    final accountType = userData['account_type'] ?? 'مستخدم عادي';
    final isCurrentUser = user.email == _currentUserEmail;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? Colors.green.shade50.withOpacity(0.8)
            : Colors.purple.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: isCurrentUser
            ? Border.all(color: Colors.green.shade400, width: 2)
            : null,
      ),
      child: Row(
        children: [
          // أزرار الإجراءات
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.edit, color: Colors.blue.shade600, size: 20),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddEditUserScreen(
                        userData: userData,
                        onUserAdded: () {
                          _loadData(); // إعادة تحميل البيانات
                        },
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.delete, color: Colors.red.shade600, size: 20),
                onPressed: () async {
                  // تأكيد الحذف
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('تأكيد الحذف'),
                      content: Text(
                          'هل أنت متأكد من حذف المستخدم "${user.username}"؟'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('إلغاء'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          style:
                              TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('حذف'),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true) {
                    try {
                      final db = await AppDatabase.database;

                      // حذف من جدول الأدمن إذا كان أدمن
                      if (userData['is_admin'] == true) {
                        await db.delete(
                          'Admins',
                          where: 'user_id = ?',
                          whereArgs: [userData['user_id']],
                        );
                      }

                      // حذف من جدول المستخدمين
                      await db.delete(
                        'Users',
                        where: 'user_id = ?',
                        whereArgs: [userData['user_id']],
                      );

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم حذف المستخدم بنجاح'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadData(); // إعادة تحميل البيانات
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('خطأ في حذف المستخدم: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(width: 12),
          // معلومات المستخدم
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isCurrentUser) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.shade400,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'أنت',
          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        user.username,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
            color: Colors.purple.shade700,
          ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isAdmin
                            ? Colors.orange.shade400
                            : Colors.blue.shade400,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        accountType,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'النقاط: ${user.totalPoints}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.purple.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // صورة المستخدم
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isAdmin ? Colors.orange.shade100 : Colors.purple.shade100,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Center(
              child: Text(
                user.username.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color:
                      isAdmin ? Colors.orange.shade700 : Colors.purple.shade700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
