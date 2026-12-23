class ChatMessage {
  final String? id;
  final String userId;
  final String role;
  final String? content;
  final String? imageUrl;
  final DateTime? createdAt;

  ChatMessage({
    this.id,
    required this.userId,
    required this.role,
    this.content,
    this.imageUrl,
    this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        role: json['role'] as String,
        content: json['content'] as String?,
        imageUrl: json['image_url'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : null,
      );
}
