import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'share_payload.dart';

/// Ponte com o `ACTION_SEND` do Android para receber texto/links compartilhados
/// de outros apps.
abstract class ShareIntentBridge {
  void setListener(void Function(SharedTextPayload payload) onShare);
  Future<SharedTextPayload?> consumeInitialShare();
}

class MethodChannelShareIntentBridge implements ShareIntentBridge {
  MethodChannelShareIntentBridge([MethodChannel? channel])
    : _channel =
          channel ??
          const MethodChannel('com.nextinfor.mycadence/share_intent');

  final MethodChannel _channel;
  void Function(SharedTextPayload payload)? _listener;

  @override
  void setListener(void Function(SharedTextPayload payload) onShare) {
    _listener = onShare;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedText') {
        final payload = SharedTextPayload.tryFromMap(call.arguments);
        if (payload != null) _listener?.call(payload);
      }
    });
  }

  @override
  Future<SharedTextPayload?> consumeInitialShare() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('consumeInitialShare');
      return SharedTextPayload.tryFromMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

final shareIntentBridgeProvider = Provider<ShareIntentBridge>(
  (_) => MethodChannelShareIntentBridge(),
);
