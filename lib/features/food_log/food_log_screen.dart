import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FoodLogScreen extends StatefulWidget {
  const FoodLogScreen({super.key});

  @override
  State<FoodLogScreen> createState() => FoodLogScreenState();
}

class FoodLogScreenState extends State<FoodLogScreen> {
  bool _loading = true;
  int _targetCalories = 2000;
  int _totalCalories = 0;
  double _totalProtein = 0;
  double _totalCarbs = 0;
  double _totalFat = 0;
  String _logDate = '';
  List<Map<String, dynamic>> _logs = [];

  String _todayWib() {
    final wib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final y = wib.year.toString().padLeft(4, '0');
    final m = wib.month.toString().padLeft(2, '0');
    final d = wib.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<String?> _signedUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      return await Supabase.instance.client.storage
          .from('food-photos')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  Future<void> reload() async {
    setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      final today = _todayWib();

      // Ambil target kalori dari profil
      final profile = await client
          .from('profiles')
          .select('daily_calorie_target')
          .eq('id', userId)
          .maybeSingle();

      final target = (profile?['daily_calorie_target'] as int?) ?? 2000;

      // Ambil log makanan khusus hari ini (WIB) -> reset otomatis tiap 24 jam
      final rows = await client
          .from('food_logs')
          .select('id, food_name, calories, protein_g, carbs_g, fat_g, image_url, created_at, log_date')
          .eq('user_id', userId)
          .eq('log_date', today)
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(rows as List);
      for (final item in list) {
        item['signed_url'] = await _signedUrl(item['image_url']?.toString());
      }

      int totalCal = 0;
      double p = 0, c = 0, f = 0;
      for (final r in list) {
        totalCal += (r['calories'] as num?)?.toInt() ?? 0;
        p += (r['protein_g'] as num?)?.toDouble() ?? 0;
        c += (r['carbs_g'] as num?)?.toDouble() ?? 0;
        f += (r['fat_g'] as num?)?.toDouble() ?? 0;
      }

      if (!mounted) return;
      setState(() {
        _targetCalories = target;
        _logDate = today;
        _logs = list;
        _totalCalories = totalCal;
        _totalProtein = p;
        _totalCarbs = c;
        _totalFat = f;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat log harian: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_targetCalories > 0)
        ? (_totalCalories / _targetCalories).clamp(0.0, 1.5)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Harian (Reset 24 Jam)'),
        backgroundColor: const Color(0xFF2ECC71),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: reload,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              color: Colors.green.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kalori Hari Ini',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          'Tanggal WIB: $_logDate',
                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_totalCalories / $_targetCalories kkal',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2ECC71),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress.toDouble(),
                        minHeight: 10,
                        backgroundColor: Colors.green.shade100,
                        color: _totalCalories > _targetCalories
                            ? Colors.redAccent
                            : const Color(0xFF2ECC71),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _macroBadge('Protein', _totalProtein, 'g', Colors.blue),
                        _macroBadge('Karbo', _totalCarbs, 'g', Colors.orange),
                        _macroBadge('Lemak', _totalFat, 'g', Colors.purple),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Makanan Tercatat Hari Ini',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_logs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.no_food, size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      const Text(
                        'Belum ada makanan tercatat hari ini.\nCeritakan atau kirim foto makanan di tab Chat!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._logs.map((item) {
                final signed = item['signed_url']?.toString() ?? '';
                final cal = (item['calories'] as num?)?.toInt() ?? 0;
                final p = (item['protein_g'] as num?)?.toDouble() ?? 0;
                final c = (item['carbs_g'] as num?)?.toDouble() ?? 0;
                final f = (item['fat_g'] as num?)?.toDouble() ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: signed.isNotEmpty
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        signed,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 56,
                          height: 56,
                          color: Colors.green.shade100,
                          child: const Icon(Icons.restaurant),
                        ),
                      ),
                    )
                        : CircleAvatar(
                      backgroundColor: Colors.green.shade100,
                      child: const Icon(
                        Icons.restaurant,
                        color: Color(0xFF2ECC71),
                      ),
                    ),
                    title: Text(
                      (item['food_name'] ?? 'Makanan').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '$cal kkal  •  P ${p.toStringAsFixed(1)}g | K ${c.toStringAsFixed(1)}g | L ${f.toStringAsFixed(1)}g',
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _macroBadge(String label, double value, String unit, Color color) {
    return Column(
      children: [
        Text(
          'label',
          style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          '${value.toStringAsFixed(1)}$unit',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}