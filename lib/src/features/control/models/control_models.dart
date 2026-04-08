import 'dart:convert';

import '../../shared/models/app_models.dart';

class ControlMonitorSnapshot {
  const ControlMonitorSnapshot({
    required this.ok,
    required this.profile,
    required this.state,
    required this.printer,
  });

  final bool ok;
  final SessionProfile profile;
  final Map<String, dynamic> state;
  final Map<String, dynamic> printer;

  factory ControlMonitorSnapshot.fromJson(Map<String, dynamic> json) {
    return ControlMonitorSnapshot(
      ok: json['ok'] as bool? ?? false,
      profile: SessionProfile.fromJson(
        Map<String, dynamic>.from(json['profile'] as Map? ?? const {}),
      ),
      state: Map<String, dynamic>.from(json['state'] as Map? ?? const {}),
      printer: Map<String, dynamic>.from(json['printer'] as Map? ?? const {}),
    );
  }

  Map<String, dynamic> get scale =>
      Map<String, dynamic>.from(state['scale'] as Map? ?? const {});
  Map<String, dynamic> get zebra =>
      Map<String, dynamic>.from(state['zebra'] as Map? ?? const {});
  Map<String, dynamic> get batch =>
      Map<String, dynamic>.from(state['batch'] as Map? ?? const {});
  Map<String, dynamic> get printRequest =>
      Map<String, dynamic>.from(state['print_request'] as Map? ?? const {});

  double? get weight => (scale['weight'] as num?)?.toDouble();
  String get unit => _fallbackString(scale['unit'], 'kg');
  bool? get stable => scale['stable'] as bool?;
  String get scaleSource => _fallbackString(scale['source'], '-');
  String get scalePort => _fallbackString(scale['port'], '-');
  String get scaleError => _fallbackString(scale['error'], '');
  String get scaleUpdatedAt => _fallbackString(scale['updated_at'], '-');

  bool get zebraConnected => zebra['connected'] as bool? ?? false;
  String get zebraName => _fallbackString(zebra['name'], '-');
  String get zebraDevicePath => _fallbackString(zebra['device_path'], '-');
  String get zebraDeviceState => _fallbackString(zebra['device_state'], '-');
  String get zebraMediaState => _fallbackString(zebra['media_state'], '-');
  String get zebraVerify => _fallbackString(zebra['verify'], '-');
  String get zebraLastEpc => _fallbackString(zebra['last_epc'], '-');
  String get zebraAction => _fallbackString(zebra['action'], '-');
  String get zebraError => _fallbackString(zebra['error'], '');

  bool get batchActive => batch['active'] as bool? ?? false;
  String get batchItemCode => _fallbackString(batch['item_code'], '-');
  String get batchItemName => _fallbackString(batch['item_name'], '-');
  String get batchWarehouse => _fallbackString(batch['warehouse'], '-');

  String get printRequestEpc => _fallbackString(printRequest['epc'], '-');
  String get printRequestStatus => _fallbackString(printRequest['status'], '-');
  String get printRequestError => _fallbackString(printRequest['error'], '');
  double? get printRequestQty => (printRequest['qty'] as num?)?.toDouble();
  String get printRequestUnit => _fallbackString(printRequest['unit'], 'kg');

  String get activePrinterEpc => _fallbackString(printer['active_epc'], '');
  String get printerMode => _fallbackString(printer['print_mode'], '-');

  List<ControlPrinterCommand> get printerHistory {
    final list = printer['history'];
    if (list is! List) {
      return const [];
    }
    return list
        .whereType<Map>()
        .map((item) =>
            ControlPrinterCommand.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  ControlPrinterCommand? get latestPrinterCommand =>
      printerHistory.isEmpty ? null : printerHistory.first;

  static String _fallbackString(Object? value, String fallback) {
    final text = (value as String?)?.trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}

class ControlPrinterCommand {
  const ControlPrinterCommand({
    required this.id,
    required this.epc,
    required this.qtyText,
    required this.itemName,
    required this.status,
    required this.error,
    required this.preview,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String epc;
  final String qtyText;
  final String itemName;
  final String status;
  final String error;
  final String preview;
  final String createdAt;
  final String updatedAt;

  factory ControlPrinterCommand.fromJson(Map<String, dynamic> json) {
    return ControlPrinterCommand(
      id: json['id'] as int? ?? 0,
      epc: (json['epc'] as String? ?? '').trim(),
      qtyText: (json['qty_text'] as String? ?? '').trim(),
      itemName: (json['item_name'] as String? ?? '').trim(),
      status: (json['status'] as String? ?? '').trim(),
      error: (json['error'] as String? ?? '').trim(),
      preview: json['preview'] as String? ?? '',
      createdAt: (json['created_at'] as String? ?? '').trim(),
      updatedAt: (json['updated_at'] as String? ?? '').trim(),
    );
  }
}

class ControlStreamEvent {
  const ControlStreamEvent({
    required this.event,
    required this.at,
    this.payload,
  });

  final String event;
  final String at;
  final Object? payload;

  factory ControlStreamEvent.fromWire({
    required String event,
    required String rawJson,
  }) {
    final Map<String, dynamic> json = Map<String, dynamic>.from(
      (rawJson.isEmpty ? <String, dynamic>{} : (jsonDecode(rawJson) as Map)),
    );
    final Object? data = json['data'];
    Object? payload = data;
    if (event == 'snapshot' && data is Map) {
      payload =
          ControlMonitorSnapshot.fromJson(Map<String, dynamic>.from(data));
    }
    return ControlStreamEvent(
      event: event,
      at: (json['at'] as String? ?? '').trim(),
      payload: payload,
    );
  }
}
