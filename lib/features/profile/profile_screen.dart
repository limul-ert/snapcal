import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api/api_client.dart';
import '../auth/auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController();
  final _targetMonthsCtrl = TextEditingController(text: '3');

  String _gender = 'male';
  String _goal = 'lose';
  String _activity = 'light';

  bool _loading = true;
  bool _calculating = false;

  int? _dailyCalorieTarget;
  Map<String, dynamic>? _result;
  Map<String, dynamic>? _savedPlan;

  static const Color _navy = Color(0xFF0F1C38);
  static const Color _deepTeal = Color(0xFF0B4352);
  static const Color _teal = Color(0xFF157A7A);
  static const Color _orange = Color(0xFFFA932C);
  static const Color _iceBg = Color(0xFFF4F7FA);
  static const Color _muted = Color(0xFF8FA3B3);
  static const Color _border = Color(0xFFD9E4EC);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      final data = await Supabase.instance.client
          .from('profiles')
          .select(
          'age, weight_kg, height_cm, gender, goal, target_weight_kg, target_months, activity_level, daily_calorie_target, advice_plan')
          .eq('id', userId)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        if (data != null) {
          _ageCtrl.text = (data['age'] ?? '').toString();
          _weightCtrl.text = (data['weight_kg'] ?? '').toString();
          _heightCtrl.text = (data['height_cm'] ?? '').toString();
          _targetWeightCtrl.text = (data['target_weight_kg'] ?? '').toString();
          _targetMonthsCtrl.text = (data['target_months'] ?? 3).toString();
          _gender = (data['gender'] ?? 'male').toString();
          _goal = (data['goal'] ?? 'lose').toString();
          _activity = (data['activity_level'] ?? 'light').toString();
          _dailyCalorieTarget = data['daily_calorie_target'] as int?;
          if (data['advice_plan'] is Map) {
            _savedPlan = Map<String, dynamic>.from(data['advice_plan'] as Map);
          }
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat profil: $e')),
      );
    }
  }

  Future<void> _calculateAndSave() async {
    final age = int.tryParse(_ageCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final height = double.tryParse(_heightCtrl.text.trim());

    if (age == null || weight == null || height == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
            Text('Usia, berat badan, dan tinggi badan wajib diisi valid')),
      );
      return;
    }

    final targetWeight = double.tryParse(_targetWeightCtrl.text.trim());
    final targetMonths = int.tryParse(_targetMonthsCtrl.text.trim());

    setState(() => _calculating = true);
    try {
      final res = await ApiClient.dio.post('/profile/plan', data: {
        'age': age,
        'weight_kg': weight,
        'height_cm': height,
        'gender': _gender,
        'goal': _goal,
        'target_weight_kg': targetWeight,
        'target_months': targetMonths,
        'activity_level': _activity,
      });

      if (!mounted) return;
      setState(() {
        _result = Map<String, dynamic>.from(res.data as Map);
        _dailyCalorieTarget = _result?['daily_calorie_target'] as int?;
        _savedPlan = _result?['plan'] is Map
            ? Map<String, dynamic>.from(_result!['plan'] as Map)
            : null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Rencana diet berhasil dihitung & disimpan!')),
      );
    } catch (e) {
      String detail = e.toString();
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data['detail'] != null) {
          detail = data['detail'].toString();
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghitung rencana: $detail')),
      );
    } finally {
      if (mounted) setState(() => _calculating = false);
    }
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
          (_) => false,
    );
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _targetMonthsCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? helper,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: icon != null ? Icon(icon, color: _teal, size: 20) : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: const TextStyle(color: _muted),
      helperStyle: const TextStyle(color: _muted, fontSize: 11.5),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _orange, width: 1.6),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _orange,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
      ],
    ),
  );

  Widget _bulletList(List<dynamic>? items, {Color iconColor = _teal}) {
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map(
            (e) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(Icons.circle, size: 7, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  e.toString(),
                  style: const TextStyle(
                    color: Color(0xFF2A3B4C),
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      )
          .toList(),
    );
  }

  Widget _planCard({
    required String title,
    required List<dynamic> items,
    required IconData icon,
    Color accent = _teal,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _bulletList(items, iconColor: accent),
        ],
      ),
    );
  }

  Widget _resultHeroCard() {
    final targetCal = _result?['daily_calorie_target'];
    final bmr = _result?['bmr'];
    final tdee = _result?['tdee'];
    final weekly = _result?['estimated_weekly_change_kg'];
    final macros = _result?['target_macros'] as Map?;

    final calToShow = targetCal ?? _dailyCalorieTarget;
    if (calToShow == null) return const SizedBox.shrink();

    final protein = macros?['protein_g'];
    final carbs = macros?['carbs_g'];
    final fat = macros?['fat_g'];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F1C38),
            Color(0xFF0B4352),
            Color(0xFF157A7A),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x550F1C38),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TARGET KALORI HARIAN',
            style: TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 11,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$calToShow',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 36,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'kkal / hari',
                style: TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (bmr != null) _heroPill('BMR', '$bmr kkal'),
              if (tdee != null) _heroPill('TDEE', '$tdee kkal'),
              if (weekly != null) _heroPill('Estimasi', '$weekly kg/minggu'),
            ],
          ),
          if (macros != null) ...[
            const SizedBox(height: 16),
            const Text(
              'TARGET MAKRO',
              style: TextStyle(
                color: Color(0xCCFFFFFF),
                fontSize: 11,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _macroBadge('Protein', '${protein ?? 0}g')),
                const SizedBox(width: 8),
                Expanded(child: _macroBadge('Karbo', '${carbs ?? 0}g')),
                const SizedBox(width: 8),
                Expanded(child: _macroBadge('Lemak', '${fat ?? 0}g')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _heroPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: _orange.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    final warning =
    (_result?['warning'] ?? _savedPlan?['peringatan'] ?? '').toString();

    final plan = _savedPlan;
    final kegiatan = (plan?['kegiatan'] as List?) ?? const [];
    final opsiMenu = (plan?['opsi_menu'] as List?) ?? const [];
    final tips = (plan?['tips'] as List?) ?? const [];
    final opsiProgram = (plan?['opsi_program'] as List?) ?? const [];

    return Scaffold(
      backgroundColor: _iceBg,
      appBar: AppBar(
        title: const Text('Profil & Rencana Diet'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _orange))
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Akun card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B4352), Color(0xFF157A7A)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330B4352),
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: _orange,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Akun Supabase Aktif',
                        style: TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          _sectionTitle('Data Diri & Tujuan'),

          DropdownButtonFormField<String>(
            initialValue: _gender,
            dropdownColor: Colors.white,
            style: const TextStyle(color: _navy, fontSize: 14),
            decoration: _fieldDecoration(
              label: 'Jenis Kelamin',
              icon: Icons.wc_rounded,
            ),
            items: const [
              DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
              DropdownMenuItem(value: 'female', child: Text('Perempuan')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _gender = v);
            },
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _ageCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: _navy),
            decoration: _fieldDecoration(
              label: 'Usia (tahun)',
              icon: Icons.cake_outlined,
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _weightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: _navy),
            decoration: _fieldDecoration(
              label: 'Berat Badan Saat Ini (kg)',
              icon: Icons.monitor_weight_outlined,
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _heightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: _navy),
            decoration: _fieldDecoration(
              label: 'Tinggi Badan (cm)',
              icon: Icons.height_rounded,
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _goal,
            dropdownColor: Colors.white,
            style: const TextStyle(color: _navy, fontSize: 14),
            decoration: _fieldDecoration(
              label: 'Tujuan',
              icon: Icons.flag_outlined,
            ),
            items: const [
              DropdownMenuItem(
                  value: 'lose', child: Text('Menurunkan Berat Badan')),
              DropdownMenuItem(
                  value: 'maintain', child: Text('Menjaga Berat Badan')),
              DropdownMenuItem(
                  value: 'gain', child: Text('Menambah Massa Otot')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _goal = v);
            },
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _targetWeightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: _navy),
            decoration: _fieldDecoration(
              label: 'Target Berat Badan (kg)',
              helper: 'Contoh: 60 jika mau turun ke 60 kg',
              icon: Icons.flag_circle_outlined,
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _targetMonthsCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: _navy),
            decoration: _fieldDecoration(
              label: 'Target Waktu (bulan)',
              helper: 'Contoh: 3 (ingin capai target dalam 3 bulan)',
              icon: Icons.calendar_month_outlined,
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _activity,
            dropdownColor: Colors.white,
            style: const TextStyle(color: _navy, fontSize: 14),
            decoration: _fieldDecoration(
              label: 'Tingkat Aktivitas Harian',
              icon: Icons.directions_run_rounded,
            ),
            items: const [
              DropdownMenuItem(
                  value: 'sedentary',
                  child: Text('Jarang olahraga / banyak duduk')),
              DropdownMenuItem(
                  value: 'light',
                  child: Text('Olahraga ringan 1-3x/minggu')),
              DropdownMenuItem(
                  value: 'moderate',
                  child: Text('Olahraga sedang 3-5x/minggu')),
              DropdownMenuItem(
                  value: 'active',
                  child: Text('Olahraga berat / kerja fisik')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _activity = v);
            },
          ),

          const SizedBox(height: 22),

          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _calculating ? null : _calculateAndSave,
              style: FilledButton.styleFrom(
                backgroundColor: _orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _calculating
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_graph_rounded, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Hitung & Simpan Rencana',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_result != null || _dailyCalorieTarget != null) ...[
            _sectionTitle('Hasil Perhitungan'),
            _resultHeroCard(),
          ],

          if (warning.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _orange.withValues(alpha: 0.7)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: _orange, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      warning,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (kegiatan.isNotEmpty ||
              opsiMenu.isNotEmpty ||
              tips.isNotEmpty ||
              opsiProgram.isNotEmpty) ...[
            _sectionTitle('Rencana dari NutriBot'),
            _planCard(
              title: 'Opsi Program',
              items: opsiProgram,
              icon: Icons.workspace_premium_rounded,
              accent: _teal,
            ),
            _planCard(
              title: 'Kegiatan yang Disarankan',
              items: kegiatan,
              icon: Icons.fitness_center_rounded,
              accent: _orange,
            ),
            _planCard(
              title: 'Opsi Menu Pendukung',
              items: opsiMenu,
              icon: Icons.restaurant_menu_rounded,
              accent: _teal,
            ),
            _planCard(
              title: 'Tips Harian',
              items: tips,
              icon: Icons.lightbulb_outline_rounded,
              accent: _orange,
            ),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}