import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

enum MessageSender { user, other }

enum MessageType { text, location, property }

enum MessageDeliveryStatus { sending, sent, failed }

class ChatSummary {
  final String id;
  final String otherParticipantId;
  final String imageUrl;
  final String name;
  final String message;
  final String time;
  final int unreadCount;
  final bool isOnline;
  final List<String> tags;

  const ChatSummary({
    required this.id,
    required this.otherParticipantId,
    required this.imageUrl,
    required this.name,
    required this.message,
    required this.time,
    this.unreadCount = 0,
    this.isOnline = false,
    this.tags = const [],
  });

  factory ChatSummary.fromJson(Map<String, dynamic> json) {
    final other = (json['other_participant'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    final lastMsg = (json['last_message'] as Map?)?.cast<String, dynamic>();

    return ChatSummary(
      id: json['id']?.toString() ?? '',
      otherParticipantId: other['id']?.toString() ?? 'unknown',
      imageUrl: other['profile_picture_url']?.toString() ?? '',
      name: other['name']?.toString() ?? 'Unknown',
      message: lastMsg?['message']?.toString().isNotEmpty == true
          ? lastMsg!['message'].toString()
          : 'No messages yet',
      time: AppFormatters.formatChatListTime(lastMsg?['created_at']?.toString()),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      isOnline: other['is_online'] == true,
      tags: List<String>.from(json['tags'] as List? ?? const []),
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final MessageSender sender;
  final DateTime? timestamp;
  final String time;
  final String? imageUrl;
  final String? cardTitle;
  final IconData? cardIcon;
  final MessageType messageType;
  final MessageDeliveryStatus deliveryStatus;
  final PropertyMessageData? propertyData;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.time,
    this.timestamp,
    this.imageUrl,
    this.cardTitle,
    this.cardIcon,
    this.messageType = MessageType.text,
    this.deliveryStatus = MessageDeliveryStatus.sent,
    this.propertyData,
  });

  factory ChatMessage.fromJson(
      Map<String, dynamic> json, String currentUserId) {
    final senderId = (json['senderId'] ??
                json['fromId'] ??
                json['sender_id'] ??
                json['from_id'])
            ?.toString() ??
        '';
    final isCurrentUser = senderId.isNotEmpty && senderId == currentUserId;

    final bool isCardMessage = json['type'] == 'card';
    MessageType msgType = MessageType.text;
    PropertyMessageData? propData;

    final rawType = json['messageType']?.toString();
    if (rawType == 'property' && json['propertyData'] != null) {
      msgType = MessageType.property;
      dynamic rawProp = json['propertyData'];
      if (rawProp is String) {
        try {
          rawProp = jsonDecode(rawProp);
        } catch (_) {}
      }
      if (rawProp is Map) {
        propData =
            PropertyMessageData.fromJson(Map<String, dynamic>.from(rawProp));
      }
    } else if (rawType == 'location' ||
        _isLocationText(json['text']?.toString() ?? '')) {
      msgType = MessageType.location;
    }

    final rawTs = json['timestamp']?.toString();
    final parsedTs = rawTs != null ? DateTime.tryParse(rawTs)?.toLocal() : null;
    final formattedTime =
        parsedTs != null ? DateFormat.jm().format(parsedTs) : '';

    final rawStatus = json['_deliveryStatus']?.toString();
    final deliveryStatus = rawStatus == 'sending'
        ? MessageDeliveryStatus.sending
        : rawStatus == 'failed'
            ? MessageDeliveryStatus.failed
            : MessageDeliveryStatus.sent;

    return ChatMessage(
      id: (json['_id'] ?? json['id'] ?? DateTime.now().microsecondsSinceEpoch)
          .toString(),
      text: json['text']?.toString() ?? '',
      sender: isCurrentUser ? MessageSender.user : MessageSender.other,
      timestamp: parsedTs,
      time: formattedTime,
      imageUrl: isCardMessage ? json['image_url']?.toString() : null,
      cardTitle: isCardMessage ? json['card_title']?.toString() : null,
      cardIcon: isCardMessage ? Icons.info_outline : null,
      messageType: msgType,
      deliveryStatus: deliveryStatus,
      propertyData: propData,
    );
  }

  static bool _isLocationText(String text) {
    return RegExp(r'Location:\s*-?\d+\.\d+,\s*-?\d+\.\d+').hasMatch(text);
  }

  Map<String, double>? get parsedLocation {
    final match =
        RegExp(r'Location:\s*(-?\d+\.\d+),\s*(-?\d+\.\d+)').firstMatch(text);
    if (match == null) return null;
    final lat = double.tryParse(match.group(1)!);
    final lon = double.tryParse(match.group(2)!);
    if (lat == null || lon == null) return null;
    return {'lat': lat, 'lon': lon};
  }
}

class PropertyMessageData {
  final String propertyId;
  final String title;
  final String type;
  final String location;
  final double price;
  final int beds;
  final int baths;
  final List<String> images;
  final String listingType;

  const PropertyMessageData({
    required this.propertyId,
    required this.title,
    required this.type,
    required this.location,
    required this.price,
    required this.beds,
    required this.baths,
    required this.images,
    required this.listingType,
  });

  factory PropertyMessageData.fromJson(Map<String, dynamic> json) {
    List<String> imagesList = [];
    if (json['images'] is List) {
      imagesList = (json['images'] as List)
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (json['image'] != null &&
        json['image'].toString().trim().isNotEmpty) {
      imagesList = [json['image'].toString()];
    }

    return PropertyMessageData(
      propertyId: (json['id'] ?? json['propertyId'] ?? json['property_id'])
              ?.toString() ??
          '',
      title: (json['title'] ?? json['name'])?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
      beds: (json['beds'] is num)
          ? (json['beds'] as num).toInt()
          : int.tryParse(json['beds']?.toString() ?? '') ?? 0,
      baths: (json['baths'] is num)
          ? (json['baths'] as num).toInt()
          : int.tryParse(json['baths']?.toString() ?? '') ?? 0,
      images: imagesList,
      listingType:
          (json['listingType'] ?? json['listing_type'])?.toString() ?? '',
    );
  }
}
