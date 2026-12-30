import 'dart:convert';

class NotificationModel {
  final String id;
  final String receiverId;
  final String receiverType;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;
  final DateTime updatedAt;

  NotificationModel({
    required this.id,
    required this.receiverId,
    required this.receiverType,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.isRead,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final dynamic jsonData = json['data'];
    Map<String, dynamic> dataMap = {};
    if (jsonData is String && jsonData.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonData);
        if (decoded is Map<String, dynamic>) {
          dataMap = decoded;
        }
      } catch (_) {
        // Ignore malformed JSON string payload.
      }
    } else if (jsonData is Map<String, dynamic>) {
      dataMap = jsonData;
    }

    final parsedCreated =
        DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now();
    final parsedUpdated =
        DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
            parsedCreated;

    return NotificationModel(
      id: json['id']?.toString() ?? '',
      receiverId: json['receiver_id']?.toString() ?? '',
      receiverType: json['receiver_type']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      data: dataMap,
      isRead: json['is_read'] == 1 || json['is_read'] == true,
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
    );
  }

  NotificationModel copyWith({
    bool? isRead,
    DateTime? updatedAt,
  }) {
    return NotificationModel(
      id: id,
      receiverId: receiverId,
      receiverType: receiverType,
      type: type,
      title: title,
      body: body,
      data: data,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'receiver_id': receiverId,
      'receiver_type': receiverType,
      'type': type,
      'title': title,
      'body': body,
      'data': jsonEncode(data),
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
