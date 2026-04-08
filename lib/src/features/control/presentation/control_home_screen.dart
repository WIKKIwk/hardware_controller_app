import '../../../core/api/mobile_api.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/common_widgets.dart';
import '../models/control_models.dart';
import 'widgets/control_dock.dart';
import 'dart:async';

import 'package:flutter/material.dart';

class ControlHomeScreen extends StatefulWidget {
  const ControlHomeScreen({
    super.key,
    this.autoConnect = true,
  });

  final bool autoConnect;

  @override
  State<ControlHomeScreen> createState() => _ControlHomeScreenState();
}

class _ControlHomeScreenState extends State<ControlHomeScreen> {
  ControlMonitorSnapshot? snapshot;
  StreamSubscription<ControlStreamEvent>? subscription;
  bool loading = true;
  bool streamConnected = false;
  String? errorText;
  Timer? reconnectTimer;

  @override
  void initState() {
    super.initState();
    if (widget.autoConnect) {
      _load();
      _startStream();
    } else {
      loading = false;
    }
  }

  @override
  void dispose() {
    reconnectTimer?.cancel();
    subscription?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        loading = true;
        errorText = null;
      });
    }
    try {
      final next = await MobileApi.instance.fetchControlMonitor();
      if (!mounted) {
        return;
      }
      setState(() {
        snapshot = next;
        loading = false;
        errorText = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        loading = false;
        errorText = '$error';
      });
    }
  }

  void _startStream() {
    subscription?.cancel();
    reconnectTimer?.cancel();
    subscription = MobileApi.instance.controlMonitorStream().listen(
      (event) {
        if (!mounted) {
          return;
        }
        if (event.event == 'snapshot' &&
            event.payload is ControlMonitorSnapshot) {
          setState(() {
            snapshot = event.payload as ControlMonitorSnapshot;
            streamConnected = true;
            loading = false;
            errorText = null;
          });
          return;
        }
        if (event.event.endsWith('_changed')) {
          streamConnected = true;
          unawaited(_load(silent: true));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) {
          return;
        }
        setState(() {
          streamConnected = false;
          errorText = '$error';
        });
        _scheduleReconnect();
      },
      onDone: () {
        if (!mounted) {
          return;
        }
        setState(() {
          streamConnected = false;
        });
        _scheduleReconnect();
      },
      cancelOnError: true,
    );
  }

  void _scheduleReconnect() {
    reconnectTimer?.cancel();
    reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || !widget.autoConnect) {
        return;
      }
      _startStream();
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = snapshot;
    final latestPrinter = current?.latestPrinterCommand;

    return AppShell(
      title: 'GSCALE Control',
      subtitle: 'Realtime monitor',
      actions: [
        AppShellIconAction(
          icon: Icons.refresh_rounded,
          onTap: () {
            _load();
            _startStream();
          },
        ),
      ],
      bottom: const ControlDock(activeTab: ControlDockTab.home),
      contentPadding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
      child: AppRefreshIndicator(
        onRefresh: () async {
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 136),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 164,
                  child: MetricBadge(
                    label: 'Weight',
                    value: current == null
                        ? '--'
                        : current.weight == null
                            ? '-- ${current.unit}'
                            : '${current.weight!.toStringAsFixed(3)} ${current.unit}',
                  ),
                ),
                SizedBox(
                  width: 164,
                  child: MetricBadge(
                    label: 'Stable',
                    value: current == null
                        ? '--'
                        : current.stable == null
                            ? 'Unknown'
                            : (current.stable! ? 'Stable' : 'Moving'),
                  ),
                ),
                SizedBox(
                  width: 164,
                  child: MetricBadge(
                    label: 'Stream',
                    value: streamConnected ? 'Live' : 'Idle',
                  ),
                ),
                SizedBox(
                  width: 164,
                  child: MetricBadge(
                    label: 'Batch',
                    value: current == null
                        ? '--'
                        : (current.batchActive ? 'Active' : 'Stopped'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: _InfoBlock(
                title: 'Scale',
                rows: [
                  _infoRow('Source', current?.scaleSource ?? '-'),
                  _infoRow('Port', current?.scalePort ?? '-'),
                  _infoRow('Updated', current?.scaleUpdatedAt ?? '-'),
                  _infoRow('Error', _emptyToDash(current?.scaleError)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: _InfoBlock(
                title: 'Printer',
                rows: [
                  _infoRow(
                      'Connected',
                      current == null
                          ? '--'
                          : (current.zebraConnected ? 'Yes' : 'No')),
                  _infoRow('Name', current?.zebraName ?? '-'),
                  _infoRow('Device', current?.zebraDevicePath ?? '-'),
                  _infoRow('State', current?.zebraDeviceState ?? '-'),
                  _infoRow('Media', current?.zebraMediaState ?? '-'),
                  _infoRow('Verify', current?.zebraVerify ?? '-'),
                  _infoRow('Last EPC', current?.zebraLastEpc ?? '-'),
                  _infoRow('Action', current?.zebraAction ?? '-'),
                  _infoRow('Error', _emptyToDash(current?.zebraError)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: _InfoBlock(
                title: 'Batch / Print',
                rows: [
                  _infoRow('Item', current?.batchItemName ?? '-'),
                  _infoRow('Code', current?.batchItemCode ?? '-'),
                  _infoRow('Warehouse', current?.batchWarehouse ?? '-'),
                  _infoRow('Print EPC', current?.printRequestEpc ?? '-'),
                  _infoRow(
                      'Print Qty',
                      current == null || current.printRequestQty == null
                          ? '-'
                          : '${current.printRequestQty!.toStringAsFixed(3)} ${current.printRequestUnit}'),
                  _infoRow('Print Status', current?.printRequestStatus ?? '-'),
                  _infoRow(
                      'Print Error', _emptyToDash(current?.printRequestError)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: _InfoBlock(
                title: 'Virtual Printer',
                rows: [
                  _infoRow('Mode', current?.printerMode ?? '-'),
                  _infoRow(
                      'Active EPC', _emptyToDash(current?.activePrinterEpc)),
                  _infoRow('Latest Status', latestPrinter?.status ?? '-'),
                  _infoRow('Latest Item', latestPrinter?.itemName ?? '-'),
                ],
                footer: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    latestPrinter?.preview.trim().isNotEmpty == true
                        ? latestPrinter!.preview
                        : 'Printer command preview hali yo‘q.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          height: 1.45,
                        ),
                  ),
                ),
              ),
            ),
            if (loading) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
            if (errorText != null && errorText!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              SoftCard(
                child: Text(
                  errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  static String _emptyToDash(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? '-' : text;
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({
    required this.title,
    required this.rows,
    this.footer,
  });

  final String title;
  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 14),
        ...rows,
        if (footer != null) footer!,
      ],
    );
  }
}
