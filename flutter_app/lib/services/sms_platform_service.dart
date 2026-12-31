import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class RawSmsMessage {
  final String sender;
  final String body;
  final DateTime date;

  const RawSmsMessage({
    required this.sender,
    required this.body,
    required this.date,
  });
}

/// Bridges Flutter to native Android SMS reader/receiver and iOS Shortcuts deep links (`masrouf://add?sms=...`).
class SmsPlatformService {
  static const MethodChannel _channel = MethodChannel('com.masrouf.tracker/sms');

  void setIncomingSmsListener(void Function(RawSmsMessage sms) onSms) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onIncomingSms' && call.arguments is Map) {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final body = args['body']?.toString() ?? '';
        if (body.trim().isEmpty) return;
        final sender = args['sender']?.toString() ?? '';
        final millis = (args['date'] as num?)?.toInt();
        onSms(
          RawSmsMessage(
            sender: sender,
            body: body,
            date: millis != null
                ? DateTime.fromMillisecondsSinceEpoch(millis)
                : DateTime.now(),
          ),
        );
      }
    });
  }

  bool get supportsDirectSmsRead =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> hasSmsPermission() async {
    if (!supportsDirectSmsRead) return false;
    try {
      return await _channel.invokeMethod<bool>('hasSmsPermission') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestSmsPermission() async {
    if (!supportsDirectSmsRead) return false;
    try {
      return await _channel.invokeMethod<bool>('requestSmsPermission') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<List<RawSmsMessage>> readRecentSms({int days = 30}) async {
    if (!supportsDirectSmsRead) return const [];
    try {
      final result = await _channel.invokeListMethod<dynamic>(
        'readRecentSms',
        {'days': days},
      );
      if (result == null) return const [];
      return result.whereType<Map>().map((raw) {
        final map = Map<String, dynamic>.from(raw);
        final millis = (map['date'] as num?)?.toInt();
        return RawSmsMessage(
          sender: map['sender']?.toString() ?? '',
          body: map['body']?.toString() ?? '',
          date: millis != null
              ? DateTime.fromMillisecondsSinceEpoch(millis)
              : DateTime.now(),
        );
      }).toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  /// Checks if the app was launched via iOS Shortcuts or Android deep link (`masrouf://add?sms=...`).
  Future<String?> consumeInitialSharedSms() async {
    try {
      return await _channel.invokeMethod<String>('getInitialSharedSms');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
