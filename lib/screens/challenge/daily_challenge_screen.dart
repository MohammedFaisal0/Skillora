import 'package:flutter/material.dart';
import '../../services/challenge_service.dart';
import '../../services/skill_service.dart';
import '../../services/points_service.dart';
import '../../models/challenge.dart';
import '../../models/skill.dart';

class DailyChallengeScreen extends StatefulWidget {
  final int userId;
  final String username;

  const DailyChallengeScreen({
    super.key,
    required this.userId,
    required this.username,
  });

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  Challenge? _dailyChallenge;
  Skill? _challengeSkill;
  bool _isLoading = true;
  bool _isCompleted = false;
  bool _isCompleting = false;
  Map<String, dynamic> _userStats = {
    'totalPoints': 0,
    'completedChallenges': 0,
    'selectedSkills': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      await _loadUserStats();
      await _loadDailyChallenge();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUserStats() async {
    try {
      final totalPoints = await PointsService.getUserPoints(widget.userId);
      final completedChallenges =
          await ChallengeService.getCompletedChallengesForUser(widget.userId);
      final selectedSkills =
          await SkillService.getUserSelectedSkills(widget.userId);

      setState(() {
        _userStats = {
          'totalPoints': totalPoints,
          'completedChallenges': completedChallenges.length,
          'selectedSkills': selectedSkills.length,
        };
      });
    } catch (e) {
      // تجاهل الأخطاء في تحميل الإحصائيات
    }
  }

  Future<void> _loadDailyChallenge() async {
    try {
      // التحقق من وجود مهارات مختارة أولاً
      final selectedSkills = await SkillService.getUserSelectedSkills(
        widget.userId,
      );

      if (selectedSkills.isEmpty) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // جلب التحدي المتاح التالي
      final challenge = await ChallengeService.getDailyChallenge(
        userId: widget.userId,
        date: DateTime.now().toIso8601String().split('T')[0],
      );

      if (challenge != null) {
        final skill = await SkillService.getSkillById(challenge.skillId);
        final isCompleted = await ChallengeService.isChallengeCompleted(
          userId: widget.userId,
          challengeId: challenge.challengeId!,
        );

        setState(() {
          _dailyChallenge = challenge;
          _challengeSkill = skill;
          _isCompleted = isCompleted;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('خطأ في تحميل التحدي اليومي: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // التحقق من وجود مهارات مختارة
  Future<bool> _hasSelectedSkills() async {
    try {
      final selectedSkills = await SkillService.getUserSelectedSkills(
        widget.userId,
      );
      return selectedSkills.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<void> _completeChallenge() async {
    if (_dailyChallenge == null) {
      return;
    }

    setState(() {
      _isCompleting = true;
    });

    try {
      print('بدء إكمال التحدي: ${_dailyChallenge!.challengeId}');

      final success = await ChallengeService.completeChallenge(
        userId: widget.userId,
        challengeId: _dailyChallenge!.challengeId!,
      );

      print('نتيجة إكمال التحدي: $success');

      if (success) {
        setState(() {
          _isCompleted = true;
          _isCompleting = false;
        });

        // تحديث الإحصائيات
        try {
          await _loadUserStats();
        } catch (e) {
          print('خطأ في تحديث الإحصائيات: $e');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🎉 تم إكمال التحدي بنجاح! +50 نقطة'),
              backgroundColor: Colors.green,
            ),
          );

          // إعادة تحميل التحدي التالي بعد ثانيتين
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              try {
                _loadDailyChallenge();
              } catch (e) {
                print('خطأ في إعادة تحميل التحدي: $e');
              }
            }
          });
        }
      } else {
        setState(() {
          _isCompleting = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('فشل في إكمال التحدي'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('خطأ في إكمال التحدي: $e');
      setState(() {
        _isCompleting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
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

          // رسالة ترحيبية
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
                  Icons.assignment,
                  size: 48,
                  color: Colors.purple.shade600,
                ),
                const SizedBox(height: 12),
                Text(
                  'تحدي اليوم',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'أكمل تحدي اليوم واكسب نقاطك',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // إحصائيات سريعة
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'النقاط الإجمالية',
                  _userStats['totalPoints'].toString(),
                  Icons.stars,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'التحديات المكتملة',
                  _userStats['completedChallenges'].toString(),
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'المهارات المختارة',
                  _userStats['selectedSkills'].toString(),
                  Icons.school,
                  Colors.blue,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // محتوى التحدي
          if (_isLoading)
            Center(
              child: Container(
                padding: const EdgeInsets.all(40),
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
                child: const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.purple),
                ),
              ),
            )
          else if (_dailyChallenge == null)
            _buildNoChallengeView()
          else
            _buildChallengeView(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildNoChallengeView() {
    return FutureBuilder<bool>(
      future: _hasSelectedSkills(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(40),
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
            child: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.purple),
              ),
            ),
          );
        }

        final hasSelectedSkills = snapshot.data ?? false;

        if (!hasSelectedSkills) {
          // لا توجد مهارات مختارة
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(40),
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
                  Icons.school,
                  size: 64,
                  color: Colors.blue.shade600,
                ),
                const SizedBox(height: 16),
                Text(
                  'لا توجد مهارات مختارة',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'يجب عليك اختيار مهارات أولاً لتتمكن من رؤية التحديات',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.add_circle,
                        color: Colors.blue.shade600,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اذهب إلى صفحة اختيار المهارات واختر المهارات التي تريد تطويرها',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          // أكملت جميع التحديات
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(40),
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
                  Icons.celebration,
                  size: 64,
                  color: Colors.orange.shade600,
                ),
                const SizedBox(height: 16),
                Text(
                  'أكملت جميع التحديات!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'مبروك! لقد أكملت جميع التحديات المتاحة للمهارات المختارة',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.star,
                        color: Colors.green.shade600,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'يمكنك اختيار مهارات جديدة أو انتظار تحديات جديدة غداً!',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildChallengeView() {
    return Column(
      children: [
        // بطاقة التحدي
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // عنوان التحدي
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _dailyChallenge!.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple.shade700,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.assignment,
                      color: Colors.purple.shade600,
                      size: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // وصف التحدي
              Text(
                _dailyChallenge!.description,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 16),

              // المهارة المرتبطة
              if (_challengeSkill != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _challengeSkill!.name,
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.school,
                            size: 16,
                            color: Colors.green.shade700,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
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
            ],
          ),
        ),

        const SizedBox(height: 24),

        // زر إكمال التحدي
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isCompleted
                  ? [Colors.green.shade400, Colors.green.shade600]
                  : [Colors.purple.shade400, Colors.purple.shade600],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: (_isCompleted ? Colors.green : Colors.purple)
                    .shade300
                    .withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _isCompleted || _isCompleting ? null : _completeChallenge,
              child: Center(
                child: _isCompleting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : _isCompleted
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle,
                                  color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                'تم إكمال التحدي',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                'أكمل التحدي',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
              ),
            ),
          ),
        ),
      ],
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
