import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/ble_provider.dart';
import '../providers/navigation_provider.dart';
import '../models/navigation_step.dart';
import '../widgets/debug_panel.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _originController = TextEditingController(text: 'Current Location');
  final _destController = TextEditingController();
  bool _loadingLocation = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NavigationProvider>().updateCurrentPosition();
    });
  }

  @override
  void dispose() {
    _originController.dispose();
    _destController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query, NavigationProvider nav) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      if (query.isNotEmpty) {
        nav.search(query);
      }
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _loadingLocation = true);
    try {
      await context.read<NavigationProvider>().updateCurrentPosition();
      _originController.text = 'Current Location';
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red[800]),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _getDirections(NavigationProvider nav) async {
    if (_destController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a destination.')),
      );
      return;
    }

    final ble = context.read<BleProvider>();
    String origin = _originController.text.trim();
    if (origin == 'Current Location' && nav.currentPosition != null) {
      origin = '${nav.currentPosition!.latitude},${nav.currentPosition!.longitude}';
    }

    await nav.startNavigation(
      origin: origin,
      destination: _destController.text.trim(),
      bleProvider: ble,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (context, nav, _) {
        return Scaffold(
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      backgroundColor: const Color(0xFF0A0D1C),
                      leading: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFFA78BFA), size: 20),
                        onPressed: () {
                          nav.stopNavigation();
                          Navigator.pop(context);
                        },
                      ),
                      title: const Text(
                        'Smart Navigation',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),

                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Input card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1F35),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFA78BFA).withOpacity(0.4)),
                              ),
                              child: Column(
                                children: [
                                  // Origin
                                  _buildTextField(
                                    controller: _originController,
                                    label: 'Start Point',
                                    icon: Icons.my_location,
                                    iconColor: const Color(0xFF34D399),
                                    readOnly: true,
                                    onTap: _useCurrentLocation,
                                  ),

                                  // Divider with arrow
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    child: Row(
                                      children: [
                                        const Expanded(child: Divider(color: Color(0xFF2A3050))),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Icon(Icons.arrow_downward, color: const Color(0xFFA78BFA).withOpacity(0.7), size: 18),
                                        ),
                                        const Expanded(child: Divider(color: Color(0xFF2A3050))),
                                      ],
                                    ),
                                  ),

                                  // Destination
                                  _buildTextField(
                                    controller: _destController,
                                    label: 'Search Destination',
                                    icon: Icons.search,
                                    iconColor: Colors.redAccent,
                                    onChanged: (v) => _onSearchChanged(v, nav),
                                  ),

                                  // Search Results List
                                  if (nav.searchResults.isNotEmpty && nav.steps.isEmpty) ...[
                                    Container(
                                      margin: const EdgeInsets.only(top: 8),
                                      constraints: const BoxConstraints(maxHeight: 200),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0D1121),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFF2A3050)),
                                      ),
                                      child: ListView.separated(
                                        shrinkWrap: true,
                                        padding: EdgeInsets.zero,
                                        itemCount: nav.searchResults.length,
                                        separatorBuilder: (_, __) => const Divider(color: Color(0xFF2A3050), height: 1),
                                        itemBuilder: (context, index) {
                                          final place = nav.searchResults[index];
                                          final name = place['display_name'] as String;
                                          return ListTile(
                                            dense: true,
                                            title: Text(name, 
                                              maxLines: 2, 
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontSize: 13),
                                            ),
                                            onTap: () {
                                              _destController.text = name;
                                              _getDirections(nav);
                                              FocusScope.of(context).unfocus();
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 16),

                                  // Get Directions button
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: nav.isLoading ? null : () => _getDirections(nav),
                                      icon: nav.isLoading
                                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                          : const Icon(Icons.directions, size: 18),
                                      label: Text(nav.isLoading ? 'Calculating...' : 'Start Navigation'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFA78BFA),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Error
                            if (nav.errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: Colors.red.withOpacity(0.4)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline,
                                        color: Colors.redAccent),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(nav.errorMessage!,
                                          style: const TextStyle(
                                              color: Colors.redAccent,
                                              fontSize: 13)),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Step list
                            if (nav.steps.isNotEmpty) ...[
                              const SizedBox(height: 28),
                              Row(
                                children: [
                                  const Text(
                                    'Route Steps',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${nav.currentStepIndex + 1} / ${nav.steps.length}',
                                    style: const TextStyle(
                                        color: Color(0xFF8891B4),
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Step navigation controls
                              Row(
                                children: [
                                  _StepNavButton(
                                    icon: Icons.skip_previous,
                                    label: 'Prev',
                                    onTap: nav.currentStepIndex > 0
                                        ? nav.previousStep
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  _StepNavButton(
                                    icon: Icons.skip_next,
                                    label: 'Next',
                                    onTap: nav.currentStepIndex <
                                            nav.steps.length - 1
                                        ? nav.nextStep
                                        : null,
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: nav.stopNavigation,
                                    icon: const Icon(Icons.stop_circle_outlined,
                                        size: 16),
                                    label: const Text('Stop'),
                                    style: TextButton.styleFrom(
                                        foregroundColor: Colors.redAccent),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),
                              ...nav.steps.asMap().entries.map(
                                    (e) => _StepTile(
                                      step: e.value,
                                      index: e.key,
                                      isCurrent: e.key == nav.currentStepIndex,
                                    ),
                                  ),
                            ],

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const DebugPanel(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color iconColor,
    bool readOnly = false,
    VoidCallback? onTap,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF8891B4), fontSize: 13),
        prefixIcon: Icon(icon, color: iconColor, size: 18),
        filled: true,
        fillColor: const Color(0xFF0D1121),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2A3050)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2A3050)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFFA78BFA), width: 1.5),
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final NavigationStep step;
  final int index;
  final bool isCurrent;

  const _StepTile(
      {required this.step, required this.index, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFFA78BFA);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCurrent
            ? activeColor.withOpacity(0.15)
            : const Color(0xFF1A1F35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? activeColor : const Color(0xFF2A3050),
          width: isCurrent ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCurrent
                  ? activeColor
                  : const Color(0xFF2A3050),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: isCurrent ? Colors.white : const Color(0xFF8891B4),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.instruction,
                  style: TextStyle(
                    color: isCurrent ? Colors.white : const Color(0xFFCDD5F3),
                    fontSize: 14,
                    fontWeight:
                        isCurrent ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (step.distance.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    step.distance,
                    style: TextStyle(
                        color: isCurrent
                            ? activeColor
                            : const Color(0xFF8891B4),
                        fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          if (isCurrent)
            const Icon(Icons.arrow_right_alt,
                color: activeColor, size: 22),
        ],
      ),
    );
  }
}

class _StepNavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _StepNavButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: enabled
              ? const Color(0xFFA78BFA).withOpacity(0.15)
              : const Color(0xFF1A1F35),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: enabled
                  ? const Color(0xFFA78BFA).withOpacity(0.4)
                  : const Color(0xFF2A3050)),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: enabled
                    ? const Color(0xFFA78BFA)
                    : const Color(0xFF8891B4),
                size: 18),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: enabled
                        ? const Color(0xFFA78BFA)
                        : const Color(0xFF8891B4),
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
