import 'package:flutter/material.dart';
import '../../services/skill_service.dart';
import '../../services/challenge_service.dart';
import '../../services/points_service.dart';
import '../../models/skill.dart';
import '../../models/challenge.dart';
import '../skill/skill_selection_screen.dart';
import '../challenge/daily_challenge_screen.dart';
import '../points/points_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../auth/login_screen.dart';
import '../progress/progress_screen.dart';

class HomeScreen extends StatefulWidget {
  final int userId;
  final String username;

  const HomeScreen({
    super.key,
    required this.userId,
    required this.username,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  bool _isSidebarOpen = false;
  bool _isLoading = true;
  Map<String, dynamic> _userStats = {
    'selectedSkills': 0,
    'completedChallenges': 0,
    'totalPoints': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    try {
      // جلب المهارات المختارة
      final selectedSkills =
          await SkillService.getUserSelectedSkills(widget.userId);

      // جلب التحديات المكتملة
      final completedChallenges =
          await ChallengeService.getCompletedChallengesForUser(widget.userId);

      // جلب النقاط الإجمالية
      final totalPoints = await PointsService.getUserPoints(widget.userId);

      setState(() {
        _userStats = {
          'selectedSkills': selectedSkills.length,
          'completedChallenges': completedChallenges.length,
          'totalPoints': totalPoints,
        };
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // New method to load all data
  Future<void> _loadData() async {
    try {
      // جلب المهارات المختارة
      final selectedSkills =
          await SkillService.getUserSelectedSkills(widget.userId);

      // جلب التحديات المكتملة
      final completedChallenges =
          await ChallengeService.getCompletedChallengesForUser(widget.userId);

      // جلب النقاط الإجمالية
      final totalPoints = await PointsService.getUserPoints(widget.userId);

      setState(() {
        _userStats = {
          'selectedSkills': selectedSkills.length,
          'completedChallenges': completedChallenges.length,
          'totalPoints': totalPoints,
        };
      });
    } catch (e) {
      // Handle error, e.g., show a snackbar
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
                    child: _buildContent(),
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
                      Icons.person,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'مرحباً بك في Skillora',
                    style: TextStyle(
                      color: Colors.white,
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
                  _buildSidebarItem('الرئيسية', Icons.home, 0),
                  _buildSidebarItem('اختيار المهارات', Icons.school, 1),
                  _buildSidebarItem('التحديات اليومية', Icons.assignment, 2),
                  _buildSidebarItem('تقدمي', Icons.trending_up, 3),
                  _buildSidebarItem('نقاطي', Icons.stars, 4),
                  _buildSidebarItem('الإشعارات', Icons.notifications, 5),
                  _buildSidebarItem('الملف الشخصي', Icons.person, 6),
                  const Divider(height: 32, thickness: 1),
                  _buildSidebarItem('تسجيل الخروج', Icons.logout, 7),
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
          if (index == 7) {
            _logout();
          } else {
            setState(() {
              _previousIndex = _selectedIndex;
              _selectedIndex = index;
            });
            // تحديث البيانات عند العودة للصفحة الرئيسية
            if (index == 0) {
              _loadUserStats();
            }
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
        return SkillSelectionScreen(
          userId: widget.userId,
          username: widget.username,
        );
      case 2:
        return DailyChallengeScreen(
          userId: widget.userId,
          username: widget.username,
        );
      case 3:
        return ProgressScreen(
          userId: widget.userId,
          username: widget.username,
        );
      case 4:
        return PointsScreen(
          userId: widget.userId,
          username: widget.username,
        );
      case 5:
        return NotificationsScreen(
          userId: widget.userId,
          username: widget.username,
        );
      case 6:
        return ProfileScreen(
          userId: widget.userId,
          username: widget.username,
        );
      default:
        return _buildDashboard();
    }
  }

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'الرئيسية';
      case 1:
        return 'اختيار المهارات';
      case 2:
        return 'التحديات اليومية';
      case 3:
        return 'تقدمي';
      case 4:
        return 'نقاطي';
      case 5:
        return 'الإشعارات';
      case 6:
        return 'الملف الشخصي';
      default:
        return 'الرئيسية';
    }
  }

  void _goBack() {
    setState(() {
      _selectedIndex = _previousIndex;
    });
    // تحديث البيانات عند العودة للصفحة الرئيسية
    if (_previousIndex == 0) {
      _loadUserStats();
    }
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          // رسالة الترحيب في الأعلى
          Container(
            width: double.infinity,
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
                Text(
                  'مرحباً ${widget.username}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'استعد لتطوير مهاراتك اليوم',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // زر تحديث البيانات
          Center(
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
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    // إعادة تحميل البيانات
                    setState(() {
                      _isLoading = true;
                    });
                    await _loadData();
                    setState(() {
                      _isLoading = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh,
                          color: Colors.purple.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'تحديث البيانات',
                          style: TextStyle(
                            color: Colors.purple.shade600,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // بطاقات الإحصائيات السريعة
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'المهارات المختارة',
                  _isLoading ? '...' : _userStats['selectedSkills'].toString(),
                  Icons.school,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'التحديات المكتملة',
                  _isLoading
                      ? '...'
                      : _userStats['completedChallenges'].toString(),
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'النقاط المكتسبة',
                  _isLoading ? '...' : _userStats['totalPoints'].toString(),
                  Icons.stars,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // بطاقات سريعة
          Row(
            children: [
              Expanded(
                child: _buildQuickCard(
                  'اختيار المهارات',
                  'اختر مهاراتك',
                  Icons.school,
                  Colors.blue,
                  () => setState(() => _selectedIndex = 1),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildQuickCard(
                  'التحدي اليومي',
                  'أكمل تحدي اليوم',
                  Icons.assignment,
                  Colors.green,
                  () => setState(() => _selectedIndex = 2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildQuickCard(
                  'تقدمي',
                  'شاهد إنجازاتك',
                  Icons.trending_up,
                  Colors.orange,
                  () => setState(() => _selectedIndex = 3),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildQuickCard(
                  'نقاطي',
                  'استعرض نقاطك',
                  Icons.stars,
                  Colors.purple,
                  () => setState(() => _selectedIndex = 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // رسالة تحفيزية
          Container(
            width: double.infinity,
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
                Icon(
                  Icons.lightbulb,
                  color: Colors.purple.shade600,
                  size: 40,
                ),
                const SizedBox(height: 12),
                Text(
                  'تذكر: كل خطوة صغيرة تقربك من هدفك الكبير!',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.purple.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'ابدأ بتحدي اليوم واكسب نقاطك الأولى',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.purple.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20), // مساحة إضافية في الأسفل
        ],
      ),
    );
  }

  Widget _buildQuickCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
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
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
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
}
