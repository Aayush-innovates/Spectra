import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/ble_provider.dart';

/// Collapsible panel showing sent BLE commands and received messages.
class DebugPanel extends StatefulWidget {
  const DebugPanel({super.key});

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _controller;
  late Animation<double> _heightAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heightAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  void _toggle() {
    setState(() {
      _isExpanded = !_isExpanded;
      _isExpanded ? _controller.forward() : _controller.reverse();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Hide panel if keyboard is open to prevent overflow
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    if (isKeyboardOpen) return const SizedBox.shrink();

    return Consumer<BleProvider>(
      builder: (_, ble, __) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0D1121),
            border: Border(
              top: BorderSide(color: Color(0xFF2A3050)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header / toggle button
              InkWell(
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.bug_report_outlined,
                          color: Color(0xFF8891B4), size: 16),
                      const SizedBox(width: 8),
                      const Text(
                        'Debug Panel',
                        style: TextStyle(
                          color: Color(0xFF8891B4),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (ble.commandLog.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${ble.commandLog.length}',
                            style: const TextStyle(
                              color: Color(0xFF00E5FF),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const Spacer(),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: const Icon(Icons.keyboard_arrow_down,
                            color: Color(0xFF8891B4), size: 20),
                      ),
                    ],
                  ),
                ),
              ),

              // Collapsed → expanded content
              SizeTransition(
                sizeFactor: _heightAnimation,
                child: SizedBox(
                  height: 200,
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const TabBar(
                          indicatorColor: Color(0xFF00E5FF),
                          labelColor: Color(0xFF00E5FF),
                          unselectedLabelColor: Color(0xFF8891B4),
                          labelStyle: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                          tabs: [
                            Tab(text: 'Sent'),
                            Tab(text: 'Received'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _LogList(
                                items: ble.commandLog,
                                color: const Color(0xFF00E5FF),
                                emptyText: 'No commands sent yet.',
                              ),
                              _LogList(
                                items: ble.receivedMessages,
                                color: const Color(0xFFA78BFA),
                                emptyText: 'No messages received.',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LogList extends StatelessWidget {
  final List<String> items;
  final Color color;
  final String emptyText;

  const _LogList({
    required this.items,
    required this.color,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: const TextStyle(color: Color(0xFF8891B4), fontSize: 12),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: items.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(top: 5, right: 8),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Text(
                items[i],
                style: TextStyle(
                  color: color.withOpacity(0.9),
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
