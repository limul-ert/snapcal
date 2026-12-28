import 'dart:math' as math;
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide MultipartFile;
import '../../core/api/api_client.dart';
import '../auth/auth_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;
  bool _loadingHistory = true;
  bool _pickingImage = false;

  static const Color _navy = Color(0xFF0F1C38);
  static const Color _deepTeal = Color(0xFF0B4352);
  static const Color _teal = Color(0xFF157A7A);
  static const Color _orange = Color(0xFFFA932C);
  static const Color _iceBg = Color(0xFFF4F7FA);
  static const Color _border = Color(0xFFD9E4EC);

  final List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  String _cleanMarkdown(String input) {
    var out = input;
    out = out.replaceAllMapped(
      RegExp(r'\*\*(.*?)\*\*'),
          (m) => m.group(1) ?? '',
    );
    out = out.replaceAllMapped(
      RegExp(r'__(.*?)__'),
          (m) => m.group(1) ?? '',
    );
    out = out.replaceAllMapped(
      RegExp(r'`(.*?)`'),
          (m) => m.group(1) ?? '',
    );
    out = out.replaceAll(RegExp(r'###\s*'), '');
    out = out.replaceAll(RegExp(r'##\s*'), '');
    out = out.replaceAll(RegExp(r'#\s*'), '');
    out = out.replaceAll(RegExp(r'^\s*---\s*$', multiLine: true), '────────');
    return out.trim();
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

  Future<void> _loadHistory() async {
    try {
      final rows = await Supabase.instance.client
          .from('chat_messages')
          .select('role, content, image_url')
          .order('created_at', ascending: true)
          .limit(100);

      final loaded = await Future.wait((rows as List).map((r) async {
        final path = r['image_url']?.toString();
        final url = await _signedUrl(path);
        return {
          'role': (r['role'] ?? 'assistant').toString(),
          'content': (r['content'] ?? '').toString(),
          'image_url': path ?? '',
          'signed_url': url ?? '',
        };
      }).toList());

      if (!mounted) return;
      setState(() {
        _messages.clear();
        if (loaded.isEmpty) {
          _messages.add({
            'role': 'assistant',
            'content':
            'Halo! Aku NutriBot 🥗. Ceritain makanan yang baru kamu makan, atau kirim foto makananmu lewat tombol kamera di kiri bawah!',
            'image_url': '',
            'signed_url': '',
          });
        } else {
          _messages.addAll(loaded);
        }
        _loadingHistory = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Gagal memuat riwayat chat: $e',
          'image_url': '',
          'signed_url': '',
        });
        _loadingHistory = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    final historyForApi = _messages
        .where((m) => (m['content'] as String?)?.trim().isNotEmpty == true)
        .where((m) => m['content'] != '[mengirim foto makanan]')
        .map((m) => {
      'role': m['role'] as String,
      'content': m['content'] as String,
    })
        .toList();

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
        'image_url': '',
        'signed_url': '',
      });
      _sending = true;
    });
    _msgCtrl.clear();
    _scrollToBottom();

    try {
      final payload = [
        ...historyForApi,
        {'role': 'user', 'content': text},
      ];

      final res = await ApiClient.dio.post(
        '/chat/send',
        data: {'messages': payload},
      );

      final reply =
      (res.data['reply'] ?? 'Maaf, aku belum bisa jawab itu.').toString();

      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': reply,
          'image_url': '',
          'signed_url': '',
        });
      });
    } catch (e) {
      String detail = e.toString();
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data['detail'] != null) {
          detail = data['detail'].toString();
        }
      }
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Gagal terhubung ke server: $detail',
          'image_url': '',
          'signed_url': '',
        });
      });
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  Future<void> _pickAndSendPhoto(ImageSource source) async {
    if (_pickingImage || _sending) return;
    setState(() => _pickingImage = true);

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (picked == null) {
        if (mounted) setState(() => _pickingImage = false);
        return;
      }

      final raw = await picked.readAsBytes();
      final compressed = await FlutterImageCompress.compressWithList(
        Uint8List.fromList(raw),
        minWidth: 1024,
        minHeight: 1024,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'user',
          'content': '[mengirim foto makanan]',
          'image_url': '',
          'signed_url': '',
        });
        _sending = true;
      });
      _scrollToBottom();

      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          compressed,
          filename: 'food.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      });

      final res = await ApiClient.dio.post('/food/analyze', data: form);

      final reply =
      (res.data['reply'] ?? 'Maaf, tidak bisa menganalisa foto.').toString();
      final path = res.data['image_url']?.toString();
      final signed = await _signedUrl(path);

      if (!mounted) return;
      setState(() {
        final lastIdx = _messages.length - 1;
        _messages[lastIdx]['image_url'] = path ?? '';
        _messages[lastIdx]['signed_url'] = signed ?? '';
        _messages.add({
          'role': 'assistant',
          'content': reply,
          'image_url': '',
          'signed_url': '',
        });
      });
    } catch (e) {
      String detail = e.toString();
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data['detail'] != null) {
          detail = data['detail'].toString();
        }
      }
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Gagal menganalisa foto: $detail',
          'image_url': '',
          'signed_url': '',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _pickingImage = false;
        });
      }
      _scrollToBottom();
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _iceBg,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: _orange),
              title: const Text('Ambil dari kamera',
                  style: TextStyle(color: _navy)),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: _orange),
              title: const Text('Pilih dari galeri',
                  style: TextStyle(color: _navy)),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _iceBg,
      appBar: AppBar(
        title: const Text('NutriBot — SnapCal'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                      (_) => false,
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loadingHistory
                ? const Center(child: CircularProgressIndicator(color: _orange))
                : ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                final isUser = m['role'] == 'user';
                final signed = (m['signed_url'] ?? '') as String;
                final content =
                _cleanMarkdown((m['content'] ?? '') as String);

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? _teal : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: isUser
                          ? null
                          : Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (signed.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              signed,
                              width: 200,
                              height: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 200,
                                height: 200,
                                color: _border,
                                child: const Icon(Icons.broken_image,
                                    color: _navy),
                              ),
                            ),
                          ),
                        if (signed.isNotEmpty) const SizedBox(height: 6),
                        if (content.isNotEmpty &&
                            content != '[mengirim foto makanan]')
                          Text(
                            content,
                            style: TextStyle(
                              color: isUser ? Colors.white : _navy,
                              height: 1.35,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_sending)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: const _TypingDots(color: _navy),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.camera_alt, color: _teal),
                    onPressed: _sending || _pickingImage
                        ? null
                        : _showPhotoSourceSheet,
                    tooltip: 'Kirim foto makanan',
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(
                        hintText: 'Ketik makanan atau pertanyaan...',
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: _sending ? null : _sendMessage,
                    style: FilledButton.styleFrom(
                      backgroundColor: _orange,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  final Color color;
  const _TypingDots({this.color = const Color(0xFF0F1C38)});

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_controller.value + i * 0.18) % 1.0;
            final sine = math.sin(phase * math.pi).clamp(0.0, 1.0);
            final dy = -3.0 * sine;
            final opacity = 0.35 + 0.65 * sine;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}