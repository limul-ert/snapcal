import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FoodLogScreen extends StatefulWidget {
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenProfile;

  const FoodLogScreen({
    super.key,
    this.onOpenChat,
    this.onOpenProfile,
  });

  @override
  State<FoodLogScreen> createState() => FoodLogScreenState();
}

class FoodLogScreenState extends State<FoodLogScreen> {
  static const Color _bg = Color(0xFF0F1C38); // Navy
  static const Color _card = Color(0xFF0B4352); // Deep Teal
  static const Color _cardBorder = Color(0xFF157A7A); // Teal
  static const Color _white = Colors.white;
  static const Color _teal = Color(0xFF157A7A);
  static const Color _orange = Color(0xFFFA932C);
  static const Color _muted = Color(0xFF8FA3B3);

  bool _loading = true;
  bool _hideCalories = false;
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

  String _greeting() {
    final hour = DateTime.now().toUtc().add(const Duration(hours: 7)).hour;
    if (hour < 11) return 'Selamat pagi,';
    if (hour < 15) return 'Selamat siang,';
    if (hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  String _formatInt(num v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final rem = s.length - i;
      buf.write(s[i]);
      if (rem > 1 && rem % 3 == 1) buf.write(',');
    }
    return buf.toString();
  }

  String _formatTime(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString())
          .toUtc()
          .add(const Duration(hours: 7));
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    } catch (_) {
      return '';
    }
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
    if (mounted) setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      final today = _todayWib();

      final profile = await client
          .from('profiles')
          .select('daily_calorie_target')
          .eq('id', userId)
          .maybeSingle();

      final target = (profile?['daily_calorie_target'] as int?) ?? 2000;

      final rows = await client
          .from('food_logs')
          .select(
          'id, food_name, calories, protein_g, carbs_g, fat_g, image_url, created_at, log_date')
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

  Widget _macroTile({
    required String label,
    required String value,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      width: 96,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: accent, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: _white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAddTile() {
    return InkWell(
      onTap: widget.onOpenChat,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 96,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _cardBorder.withValues(alpha: 0.6)),
        ),
        child: const Center(
          child: Icon(Icons.add_rounded, color: _orange, size: 30),
        ),
      ),
    );
  }

  Widget _foodCard(Map<String, dynamic> item) {
    final signed = item['signed_url']?.toString() ?? '';
    final cal = (item['calories'] as num?)?.toInt() ?? 0;
    final p = (item['protein_g'] as num?)?.toDouble() ?? 0;
    final c = (item['carbs_g'] as num?)?.toDouble() ?? 0;
    final f = (item['fat_g'] as num?)?.toDouble() ?? 0;
    final name = (item['food_name'] ?? 'Makanan').toString();
    final time = _formatTime(item['created_at']);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: signed.isNotEmpty
                    ? Image.network(
                  signed,
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 34,
                    height: 34,
                    color: _cardBorder,
                    child: const Icon(Icons.restaurant_rounded,
                        size: 18, color: Colors.white),
                  ),
                )
                    : Container(
                  width: 34,
                  height: 34,
                  color: _cardBorder,
                  child: const Icon(Icons.restaurant_rounded,
                      size: 18, color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      time.isEmpty ? _logDate : time,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            '+ ${_formatInt(cal)} kkal',
            style: const TextStyle(
              color: _orange,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'P ${p.toStringAsFixed(0)}g · K ${c.toStringAsFixed(0)}g · L ${f.toStringAsFixed(0)}g',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final displayName = (user?.userMetadata?['full_name'] ??
        user?.email?.split('@').first ??
        'User')
        .toString();

    final progress = (_targetCalories > 0)
        ? (_totalCalories / _targetCalories).clamp(0.0, 1.0)
        : 0.0;
    final over = _totalCalories > _targetCalories;

    final photoLogs = _logs
        .where((e) => (e['signed_url']?.toString() ?? '').isNotEmpty)
        .take(6)
        .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          top: true,
          bottom: false,
          minimum: const EdgeInsets.only(top: 32),
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _orange))
              : RefreshIndicator(
            color: _orange,
            backgroundColor: _card,
            onRefresh: reload,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // HERO CARD
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0B4352),
                              Color(0xFF157A7A),
                            ],
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x550B4352),
                              blurRadius: 24,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.menu_rounded,
                                    color: Colors.white, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _greeting(),
                                        style: const TextStyle(
                                          color: Color(0xCCFFFFFF),
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: reload,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    color: Colors.white,
                                  ),
                                  tooltip: 'Refresh',
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'TOTAL KALORI HARI INI',
                                  style: TextStyle(
                                    color: Color(0xCCFFFFFF),
                                    fontSize: 11,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => setState(() =>
                                  _hideCalories = !_hideCalories),
                                  child: Icon(
                                    _hideCalories
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  _hideCalories
                                      ? '••••'
                                      : _formatInt(_totalCalories),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 34,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '/ ${_formatInt(_targetCalories)} kkal',
                                  style: const TextStyle(
                                    color: Color(0xCCFFFFFF),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress.toDouble(),
                                minHeight: 8,
                                backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                                color: over
                                    ? const Color(0xFFFF5A5F)
                                    : _orange,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: widget.onOpenProfile,
                                    borderRadius:
                                    BorderRadius.circular(40),
                                    child: Container(
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _bg,
                                        borderRadius:
                                        BorderRadius.circular(40),
                                      ),
                                      child: const Text(
                                        'Target',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: InkWell(
                                    onTap: widget.onOpenChat,
                                    borderRadius:
                                    BorderRadius.circular(40),
                                    child: Container(
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                        BorderRadius.circular(40),
                                      ),
                                      child: const Text(
                                        'Tambah',
                                        style: TextStyle(
                                          color: Color(0xFF0F1C38),
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text(
                            'Ringkasan Makro',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'ketuk + untuk catat',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 104,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _quickAddTile(),
                            const SizedBox(width: 10),
                            _macroTile(
                              label: 'Protein',
                              value:
                              '${_totalProtein.toStringAsFixed(1)}g',
                              accent: const Color(0xFF64B5F6),
                              icon: Icons.fitness_center_rounded,
                            ),
                            const SizedBox(width: 10),
                            _macroTile(
                              label: 'Karbo',
                              value: '${_totalCarbs.toStringAsFixed(1)}g',
                              accent: _orange,
                              icon: Icons.bakery_dining_rounded,
                            ),
                            const SizedBox(width: 10),
                            _macroTile(
                              label: 'Lemak',
                              value: '${_totalFat.toStringAsFixed(1)}g',
                              accent: const Color(0xFFB388FF),
                              icon: Icons.opacity_rounded,
                            ),
                            if (photoLogs.isNotEmpty) ...[
                              const SizedBox(width: 10),
                              for (final p in photoLogs)
                                Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(18),
                                    child: Image.network(
                                      p['signed_url'].toString(),
                                      width: 96,
                                      height: 104,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Riwayat Makanan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Tanggal WIB: $_logDate',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (_logs.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 34, horizontal: 20),
                          decoration: BoxDecoration(
                            color: _card,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                                color: _cardBorder.withValues(alpha: 0.6)),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.no_food_rounded,
                                  size: 48, color: _orange),
                              const SizedBox(height: 10),
                              const Text(
                                'Belum ada makanan tercatat hari ini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Ceritakan atau kirim foto makanan di tab Chat.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _orange,
                                  foregroundColor: _bg,
                                ),
                                onPressed: widget.onOpenChat,
                                child: const Text('Buka Chat'),
                              ),
                            ],
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _logs.length,
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.15,
                          ),
                          itemBuilder: (context, i) => _foodCard(_logs[i]),
                        ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}