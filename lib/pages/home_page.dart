import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/user_storage_service.dart';
import '../water_theme.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic> user;

  const HomePage({Key? key, required this.user}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  static const _demoMode = String.fromEnvironment('WATER_DEMO') == 'true';

  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _locLoading = false;
  bool _submitting = false;
  String? _feedbackMessage;
  Color? _feedbackColor;
  int _feedbackSerial = 0;

  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  bool _speechListening = false;
  bool _erasing = false;

  String _sourceType = 'Community tap';
  String _urgency = _demoMode ? 'high' : 'medium';
  List<Map<String, dynamic>> _myReports = [];
  bool _historyLoading = true;

  static const _sources = [
    'Community tap',
    'School well',
    'River edge',
    'Home storage',
  ];
  static const _urgencies = ['low', 'medium', 'high'];

  @override
  void initState() {
    super.initState();
    _phoneController.text = (widget.user['phone'] ?? '').toString();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _initializeSpeech();
    _loadMyReports();
  }

  @override
  void dispose() {
    _locationController.dispose();
    _phoneController.dispose();
    _dataController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializeSpeech() async {
    try {
      _speechEnabled = await _speechToText.initialize();
    } catch (_) {
      _speechEnabled = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> _startListening() async {
    if (!_speechEnabled || _speechListening) return;
    setState(() => _speechListening = true);
    await _speechToText.listen(
      onResult: (result) {
        setState(() {
          _dataController.text = result.recognizedWords;
          if (result.finalResult) _speechListening = false;
        });
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        partialResults: true,
      ),
    );
  }

  Future<void> _stopListening() async {
    if (!_speechListening) return;
    await _speechToText.stop();
    if (mounted) setState(() => _speechListening = false);
  }

  Future<void> _handleSpeechPressed() async {
    if (_speechListening) {
      await _stopListening();
      return;
    }
    if (_demoMode) {
      setState(() => _speechListening = true);
      await Future.delayed(const Duration(milliseconds: 850));
      if (!mounted) return;
      setState(() {
        _dataController.text =
            'Turbidity is high and there is a slight sewage smell near the community tap. Families have stopped using it for drinking water this morning.';
        _speechListening = false;
      });
      _showSnack('Demo voice transcript inserted', color: Colors.green);
      return;
    }
    if (_speechEnabled) {
      await _startListening();
    }
  }

  void _showSnack(String message, {Color? color}) {
    if (!mounted) return;
    final serial = ++_feedbackSerial;
    setState(() {
      _feedbackMessage = message;
      _feedbackColor = color ?? WaterColors.ink;
    });
    Timer(const Duration(milliseconds: 2800), () {
      if (mounted && serial == _feedbackSerial) {
        setState(() {
          _feedbackMessage = null;
          _feedbackColor = null;
        });
      }
    });
  }

  Future<void> _eraseMyData() async {
    final email = (widget.user['email'] ?? '').toString();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Erase your local water data?'),
          content: Text(
            'This removes the account and every report, direct message, legacy report row or sample linked to $email from this device. Other accounts and reports remain. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: WaterColors.coral,
                foregroundColor: WaterColors.onAccent,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Erase my data'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _erasing = true);
    final erased = await UserStorageService.eraseUserData(email);
    if (!mounted) return;
    if (erased) {
      if (_demoMode) {
        await UserStorageService.markDemoDataErased();
        if (!mounted) return;
      }
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      return;
    }
    setState(() => _erasing = false);
    _showSnack(
      'Could not erase the device-local records. Please retry.',
      color: Colors.red,
    );
  }

  Future<void> _autoFetchLocation() async {
    if (_demoMode) {
      setState(() => _locLoading = true);
      _animationController.repeat(reverse: true);
      await Future.delayed(const Duration(milliseconds: 850));
      if (!mounted) return;
      setState(() {
        _locationController.text = '11.016841, 76.955832';
        _locLoading = false;
      });
      _animationController.stop();
      _animationController.reset();
      _showSnack('Demo GPS fix filled locally', color: Colors.green);
      return;
    }

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack(
          'Location services are disabled. Please enable GPS.',
          color: Colors.red,
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showSnack(
          'Location permission is required to auto-fill.',
          color: Colors.red,
        );
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showSnack(
          'Permission permanently denied. Enable it in Settings.',
          color: Colors.red,
        );
        return;
      }
      setState(() => _locLoading = true);
      _animationController.repeat(reverse: true);
      Position pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.best,
          timeLimit: const Duration(seconds: 15),
        );
      } on TimeoutException {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          pos = last;
        } else {
          rethrow;
        }
      }
      setState(() {
        _locationController.text =
            '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}';
      });
    } catch (e) {
      _showSnack('Failed to fetch location: $e', color: Colors.red);
    } finally {
      _animationController.stop();
      _animationController.reset();
      if (mounted) setState(() => _locLoading = false);
    }
  }

  Future<void> _loadMyReports() async {
    final email = (widget.user['email'] ?? '').toString();
    final messages = await UserStorageService.getMessages();
    if (!mounted) return;
    setState(() {
      _myReports = messages
          .where((m) => m['fromEmail'] == email)
          .toList()
          .reversed
          .toList();
      _historyLoading = false;
    });
  }

  Future<void> _submit() async {
    final loc = _locationController.text.trim();
    final phone = _phoneController.text.trim();
    final data = _dataController.text.trim();
    if (loc.isEmpty || phone.isEmpty || data.isEmpty) {
      final missing = <String>[
        if (loc.isEmpty) 'a location',
        if (phone.isEmpty) 'a contact phone number',
        if (data.isEmpty) 'field observations',
      ];
      final missingText = missing.length == 1
          ? missing.first
          : '${missing.sublist(0, missing.length - 1).join(', ')} and ${missing.last}';
      _showSnack(
        'Add $missingText before storing the report.',
        color: Colors.red,
      );
      return;
    }
    final phoneDigits = phone.replaceAll(RegExp(r'\D'), '');
    if (phoneDigits.length < 7) {
      _showSnack(
        'Enter a reachable contact phone number for officer follow-up.',
        color: Colors.red,
      );
      return;
    }
    if (loc.trim().length < 3) {
      _showSnack(
        'Add a usable location or GPS fix before storing the report.',
        color: Colors.red,
      );
      return;
    }
    if (_submitting) return;
    setState(() => _submitting = true);
    final ok = await UserStorageService.saveMessage(
      fromEmail: (widget.user['email'] ?? '').toString(),
      fromName: (widget.user['name'] ?? '').toString(),
      role: (widget.user['role'] ?? '').toString(),
      message: data,
      phone: phone,
      location: loc,
      sourceType: _sourceType,
      urgency: _urgency,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      _dataController.clear();
      await _loadMyReports();
      _showSnack(
        'Report stored offline and queued for the health officer',
        color: Colors.green,
      );
    } else {
      _showSnack(
        'Failed to save report locally. Please retry.',
        color: Colors.red,
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'resolved':
        return WaterColors.green;
      case 'investigating':
        return WaterColors.amber;
      default:
        return WaterColors.blue;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'resolved':
        return 'Resolved';
      case 'investigating':
        return 'Investigating';
      default:
        return 'New report';
    }
  }

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'high':
        return WaterColors.coral;
      case 'low':
        return WaterColors.green;
      default:
        return WaterColors.amber;
    }
  }

  String _formatTime(String? iso) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return 'local device time unavailable';
    final local = parsed.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)} ${two(local.hour)}:${two(local.minute)}';
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12.5, color: WaterColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _choiceRow({
    required String label,
    required List<String> values,
    required String selected,
    required ValueChanged<String> onSelected,
    Color Function(String value)? colorFor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values.map((value) {
            final active = selected == value;
            final valueColor = colorFor?.call(value) ?? WaterColors.aqua;
            return ChoiceChip(
              label: Text(value),
              selected: active,
              onSelected: (_) => onSelected(value),
              selectedColor: valueColor,
              labelStyle: TextStyle(
                color: active ? WaterColors.onAccent : WaterColors.ink,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              ),
              side: BorderSide(
                color: active ? valueColor : WaterColors.line.withOpacity(0.7),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _inputCard({required Widget child}) {
    return waterPanel(padding: const EdgeInsets.all(16), child: child);
  }

  InputDecoration _inputDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: WaterColors.inputFill,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: WaterColors.line.withOpacity(0.7)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    );
  }

  Widget _statusPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _reportCard(Map<String, dynamic> report) {
    final status = (report['status'] ?? 'new').toString();
    final urgency = (report['urgency'] ?? 'medium').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    (report['sourceType'] ?? 'Water source').toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                _statusPill(_statusLabel(status), _statusColor(status)),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              (report['message'] ?? '').toString(),
              style: const TextStyle(height: 1.35),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _statusPill('$urgency urgency', _urgencyColor(urgency)),
                _statusPill(
                  (report['location'] ?? 'no location').toString(),
                  WaterColors.blue,
                ),
                _statusPill(
                  _formatTime(report['createdAt']?.toString()),
                  WaterColors.muted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = WaterColors.aqua;
    final speechAvailable = _speechEnabled || _demoMode;

    return Scaffold(
      backgroundColor: WaterColors.abyss,
      appBar: AppBar(
        backgroundColor: WaterColors.abyss,
        foregroundColor: WaterColors.ink,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'FIELD REPORTER',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: WaterColors.aqua,
              ),
            ),
            Text(
              (widget.user['name'] ?? '').toString(),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _erasing ? null : _eraseMyData,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Erase my local data',
          ),
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).clearSnackBars();
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/', (route) => false);
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadMyReports,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: WaterColors.panelSoft,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: WaterColors.line.withOpacity(0.65)),
                        ),
                        child: Stack(
                          children: [
                            const Positioned.fill(
                              child: WaterContours(color: WaterColors.aqua, opacity: 0.07),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: WaterColors.aqua.withOpacity(0.11),
                                          borderRadius: BorderRadius.circular(13),
                                        ),
                                        child: const Icon(
                                          Icons.offline_pin_outlined,
                                          color: WaterColors.aqua,
                                          size: 21,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'OFFLINE FIELD DESK',
                                              style: TextStyle(
                                                color: WaterColors.aqua,
                                                fontSize: 11,
                                                letterSpacing: 1.55,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Reports are stored on this device first.',
                                              style: TextStyle(
                                                color: WaterColors.ink,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.25,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Officer review updates appear in your history below.',
                                              style: TextStyle(
                                                color: WaterColors.muted,
                                                fontSize: 13,
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 7,
                                    children: [
                                      _statusPill('${_myReports.length} local reports', WaterColors.aqua),
                                      _statusPill('officer-visible status', WaterColors.amber),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _sectionTitle(
                        'New water-quality report',
                        'Voice note, GPS fix, source type and urgency become one offline record.',
                      ),
                      _inputCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _choiceRow(
                              label: 'Water source',
                              values: _sources,
                              selected: _sourceType,
                              onSelected: (value) =>
                                  setState(() => _sourceType = value),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _locationController,
                                    decoration: _inputDecoration(
                                      'Location',
                                      'Enter location or use GPS',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AnimatedBuilder(
                                  animation: _animation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _locLoading
                                          ? _animation.value
                                          : 1.0,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                        ),
                                        onPressed: _locLoading
                                            ? null
                                            : _autoFetchLocation,
                                        icon: _locLoading
                                            ? SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: primaryColor,
                                                    ),
                                              )
                                            : Icon(
                                                Icons.my_location,
                                                color: primaryColor,
                                                size: 18,
                                              ),
                                        label: Text(
                                          'GPS',
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration(
                                'Contact phone',
                                'Phone number',
                              ),
                            ),
                            const SizedBox(height: 14),
                            _choiceRow(
                              label: 'Urgency',
                              values: _urgencies,
                              selected: _urgency,
                              onSelected: (value) =>
                                  setState(() => _urgency = value),
                              colorFor: _urgencyColor,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _dataController,
                                    maxLines: 5,
                                    minLines: 3,
                                    decoration: _inputDecoration(
                                      'Field observations',
                                      'Describe colour, smell, turbidity, usage risk or voice your report',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                  onPressed: (speechAvailable || _demoMode)
                                      ? _handleSpeechPressed
                                      : null,
                                  icon: Icon(
                                    _speechListening
                                        ? Icons.mic
                                        : Icons.mic_none,
                                    color: _speechListening
                                        ? Colors.red
                                        : ((speechAvailable || _demoMode)
                                              ? primaryColor
                                              : Colors.grey),
                                    size: 19,
                                  ),
                                  label: Text(
                                    _speechListening ? 'Stop' : 'Voice',
                                    style: TextStyle(
                                      color: _speechListening
                                          ? Colors.red
                                          : ((speechAvailable || _demoMode)
                                                ? primaryColor
                                                : Colors.grey),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (_feedbackMessage != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: (_feedbackColor ?? WaterColors.ink)
                                      .withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: (_feedbackColor ?? WaterColors.ink)
                                        .withOpacity(0.28),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 18,
                                      color: _feedbackColor ?? WaterColors.ink,
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        _feedbackMessage!,
                                        style: const TextStyle(
                                          color: WaterColors.ink,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _submitting ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: WaterColors.aqua,
                                  foregroundColor: WaterColors.onAccent,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.save_outlined,
                                        size: 20,
                                      ),
                                label: Text(
                                  _submitting
                                      ? 'Saving offline…'
                                      : 'Store report offline',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle(
                              'My offline report history',
                              'The status changes when the health officer reviews the shared local queue.',
                            ),
                          ),
                          if (_historyLoading)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      if (!_historyLoading && _myReports.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'No reports stored on this device yet.',
                            ),
                          ),
                        )
                      else
                        ..._myReports.map(_reportCard),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
