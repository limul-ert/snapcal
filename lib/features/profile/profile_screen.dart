import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api/api_client.dart';
import '../auth/auth_screen.dart';
import 'package:dio/dio.dart';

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

  Map<String, dynamic>? _result;
  Map<String, dynamic>? _savedPlan;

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
            content: Text('Usia, berat badan, dan tinggi badan wajib diisi valid')),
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

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );

  Widget _bulletList(List<dynamic>? items) {
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map((e) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  '),
            Expanded(child: Text(e.toString())),
          ],
        ),
      ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    final warning =
    (_result?['warning'] ?? _savedPlan?['peringatan'] ?? '').toString();
    final targetCal = _result?['daily_calorie_target'];
    final bmr = _result?['bmr'];
    final tdee = _result?['tdee'];
    final weekly = _result?['estimated_weekly_change_kg'];
    final macros = _result?['target_macros'] as Map?;

    final plan = _savedPlan;
    final kegiatan = (plan?['kegiatan'] as List?) ?? const [];
    final opsiMenu = (plan?['opsi_menu'] as List?) ?? const [];
    final tips = (plan?['tips'] as List?) ?? const [];
    final opsiProgram = (plan?['opsi_program'] as List?) ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Rencana Diet'),
        backgroundColor: const Color(0xFF2ECC71),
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
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            color: Colors.green.shade50,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF2ECC71),
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(email,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Akun Supabase Aktif'),
            ),
          ),
          _sectionTitle('Data Diri & Tujuan'),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: const InputDecoration(
              labelText: 'Jenis Kelamin',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
              DropdownMenuItem(value: 'female', child: Text('Perempuan')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _gender = v);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ageCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Usia (tahun)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _weightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Berat Badan Saat Ini (kg)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _heightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tinggi Badan (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _goal,
            decoration: const InputDecoration(
              labelText: 'Tujuan',
              border: OutlineInputBorder(),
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
          const SizedBox(height: 10),
          TextField(
            controller: _targetWeightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Target Berat Badan (kg)',
              border: OutlineInputBorder(),
              helperText: 'Contoh: 60 jika mau turun ke 60 kg',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _targetMonthsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Target Waktu (bulan)',
              border: OutlineInputBorder(),
              helperText: 'Contoh: 3 (ingin capai target dalam 3 bulan)',
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _activity,
            decoration: const InputDecoration(
              labelText: 'Tingkat Aktivitas Harian',
              border: OutlineInputBorder(),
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
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _calculating ? null : _calculateAndSave,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2ECC71),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _calculating
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
                : const Text('Hitung & Simpan Rencana'),
          ),
          if (targetCal != null) ...[
            _sectionTitle('Hasil Perhitungan Kalori'),
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target Kalori Harian: $targetCal kkal',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2ECC71),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('BMR: $bmr kkal  •  TDEE: $tdee kkal'),
                    Text('Estimasi perubahan: $weekly kg/minggu'),
                    if (macros != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Makro: P ${macros['protein_g']}g | K ${macros['carbs_g']}g | L ${macros['fat_g']}g',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (warning.isNotEmpty) ...[
            const SizedBox(height: 10),
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(child: Text(warning)),
                  ],
                ),
              ),
            ),
          ],
          if (kegiatan.isNotEmpty ||
              opsiMenu.isNotEmpty ||
              tips.isNotEmpty ||
              opsiProgram.isNotEmpty) ...[
            _sectionTitle('Kegiatan & Opsi dari NutriBot'),
            if (opsiProgram.isNotEmpty) ...[
              const Text('Opsi Program:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              _bulletList(opsiProgram),
              const SizedBox(height: 8),
            ],
            if (kegiatan.isNotEmpty) ...[
              const Text('Kegiatan yang Disarankan:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              _bulletList(kegiatan),
              const SizedBox(height: 8),
            ],
            if (opsiMenu.isNotEmpty) ...[
              const Text('Opsi Menu Pendukung:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              _bulletList(opsiMenu),
              const SizedBox(height: 8),
            ],
            if (tips.isNotEmpty) ...[
              const Text('Tips Harian:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              _bulletList(tips),
            ],
          ],
        ],
      ),
    );
  }
}