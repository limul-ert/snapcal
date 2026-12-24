import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final _targetCtrl = TextEditingController(text: '2000');

  String _goal = 'maintain';
  bool _loading = true;
  bool _saving = false;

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
          .select('age, weight_kg, height_cm, goal, daily_calorie_target')
          .eq('id', userId)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        if (data != null) {
          _ageCtrl.text = (data['age'] ?? '').toString();
          _weightCtrl.text = (data['weight_kg'] ?? '').toString();
          _heightCtrl.text = (data['height_cm'] ?? '').toString();
          _goal = (data['goal'] ?? 'maintain').toString();
          _targetCtrl.text = (data['daily_calorie_target'] ?? 2000).toString();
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

  Future<void> _saveProfile() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _saving = true);
    try {
      await Supabase.instance.client.from('profiles').update({
        'age': int.tryParse(_ageCtrl.text.trim()),
        'weight_kg': double.tryParse(_weightCtrl.text.trim()),
        'height_cm': double.tryParse(_heightCtrl.text.trim()),
        'goal': _goal,
        'daily_calorie_target':
        int.tryParse(_targetCtrl.text.trim()) ?? 2000,
      }).eq('id', userId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil & target kalori berhasil disimpan!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan profil: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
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
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Target'),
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
              title: Text(
                email,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Akun Supabase Aktif'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ageCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Usia (tahun)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Berat Badan (kg)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _heightCtrl,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tinggi Badan (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _goal,
            decoration: const InputDecoration(
              labelText: 'Tujuan Diet',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'lose',
                child: Text('Menurunkan Berat Badan'),
              ),
              DropdownMenuItem(
                value: 'maintain',
                child: Text('Menjaga Berat Badan'),
              ),
              DropdownMenuItem(
                value: 'gain',
                child: Text('Menambah Massa Otot'),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _goal = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _targetCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Target Kalori Harian (kkal)',
              border: OutlineInputBorder(),
              helperText: 'Dipakai untuk progress bar di halaman Log Harian',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _saveProfile,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2ECC71),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _saving
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Text('Simpan Profil'),
          ),
        ],
      ),
    );
  }
}