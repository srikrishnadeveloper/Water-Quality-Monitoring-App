import 'package:flutter/material.dart';
import '../services/user_storage_service.dart';
import '../water_theme.dart';

class AdminPage extends StatefulWidget {
  final Map<String, dynamic> admin;
  const AdminPage({Key? key, required this.admin}) : super(key: key);

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int _usersCount = 0;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  String _filter = 'all';
  String? _updatingId;

  static const _filters = ['all', 'new', 'investigating', 'resolved'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final users = await UserStorageService.getUsersByRole('user');
    final messages = await UserStorageService.getMessages();
    if (!mounted) return;
    setState(() {
      _usersCount = users.length;
      _messages = messages.reversed.toList();
      _loading = false;
    });
  }

  int _countStatus(String status) {
    if (status == 'all') return _messages.length;
    return _messages.where((m) => (m['status'] ?? 'new') == status).length;
  }

  List<Map<String, dynamic>> get _visibleMessages {
    if (_filter == 'all') return _messages;
    return _messages.where((m) => (m['status'] ?? 'new') == _filter).toList();
  }

  Future<void> _setStatus(Map<String, dynamic> message, String status) async {
    final id = (message['id'] ?? '').toString();
    if (id.isEmpty || _updatingId != null) return;
    setState(() => _updatingId = id);
    final ok = await UserStorageService.updateMessageStatus(id, status);
    if (!mounted) return;
    setState(() => _updatingId = null);
    if (ok) {
      await _loadData();
      _showSnack(
        'Report marked ${_statusLabel(status).toLowerCase()}',
        WaterColors.green,
      );
    } else {
      _showSnack(
        'Could not update the local report status',
        Colors.red.shade700,
      );
    }
  }

  void _showSnack(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: color,
        width: 430,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    if (parsed == null) return 'time unavailable';
    final local = parsed.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)} ${two(local.hour)}:${two(local.minute)}';
  }

  Widget _pill(String label, Color color) {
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

  Widget _statCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Card(
        elevation: 1.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.13),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: WaterColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    required Color color,
    bool filled = false,
  }) {
    final style = filled
        ? ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: WaterColors.abyss,
          )
        : OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color.withOpacity(0.55)),
          );
    final child = filled
        ? ElevatedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 17),
            label: Text(label),
            style: style,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 17),
            label: Text(label),
            style: style,
          );
    return child;
  }

  Widget _messageCard(Map<String, dynamic> message) {
    final status = (message['status'] ?? 'new').toString();
    final urgency = (message['urgency'] ?? 'medium').toString();
    final id = (message['id'] ?? '').toString();
    final updating = _updatingId == id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (message['sourceType'] ?? 'Water source').toString(),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${message['fromName'] ?? 'Unknown reporter'} · ${message['fromEmail'] ?? 'no email'}',
                        style: TextStyle(
                          color: WaterColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _pill(_statusLabel(status), _statusColor(status)),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              (message['message'] ?? '').toString(),
              style: const TextStyle(fontSize: 15, height: 1.42),
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 8,
              runSpacing: 7,
              children: [
                _pill('$urgency urgency', _urgencyColor(urgency)),
                _pill('Phone ${message['phone'] ?? '-'}', Colors.blueGrey),
                _pill(
                  (message['location'] ?? 'no location').toString(),
                  WaterColors.aqua,
                ),
                _pill(
                  'filed ${_formatTime(message['createdAt']?.toString())}',
                  WaterColors.muted,
                ),
                if ((message['updatedAt'] ?? '').toString().isNotEmpty)
                  _pill(
                    'updated ${_formatTime(message['updatedAt']?.toString())}',
                    WaterColors.muted,
                  ),
              ],
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 9,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (updating)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                if (status == 'new')
                  _actionButton(
                    label: 'Start investigation',
                    icon: Icons.fact_check_outlined,
                    color: WaterColors.amber,
                    filled: true,
                    onPressed: updating
                        ? null
                        : () => _setStatus(message, 'investigating'),
                  ),
                if (status == 'investigating')
                  _actionButton(
                    label: 'Mark resolved',
                    icon: Icons.verified_outlined,
                    color: WaterColors.green,
                    filled: true,
                    onPressed: updating
                        ? null
                        : () => _setStatus(message, 'resolved'),
                  ),
                if (status != 'new')
                  _actionButton(
                    label: 'Reopen',
                    icon: Icons.replay_outlined,
                    color: WaterColors.muted,
                    onPressed: updating
                        ? null
                        : () => _setStatus(message, 'new'),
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
    final primary = WaterColors.amber;
    final visible = _visibleMessages;

    return Scaffold(
      backgroundColor: WaterColors.abyss,
      appBar: AppBar(
        backgroundColor: WaterColors.abyss,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'HEALTH OFFICER',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: WaterColors.amber,
              ),
            ),
            Text(
              (widget.admin['name'] ?? '').toString(),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: WaterColors.line.withOpacity(0.55)),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF123B43), Color(0xFF071F29)],
                              ),
                            ),
                            child: Stack(
                              children: [
                                const Positioned.fill(
                                  child: WaterContours(
                                    color: WaterColors.amber,
                                    opacity: 0.14,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      waterEyebrow('officer review desk', WaterColors.amber),
                                      const SizedBox(height: 11),
                                      const Text(
                                        'Every field report becomes\nan actionable water-risk decision.',
                                        style: TextStyle(
                                          color: WaterColors.ink,
                                          fontSize: 29,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -1.1,
                                          height: 1.03,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'The officer reads the same offline device-local queue, filters by operational state and writes the review status back for the reporter.',
                                        style: TextStyle(
                                          color: WaterColors.muted,
                                          height: 1.4,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              _statCard(
                                'Reporters',
                                '$_usersCount',
                                WaterColors.blue,
                                Icons.groups_outlined,
                              ),
                              const SizedBox(width: 10),
                              _statCard(
                                'Reports',
                                '${_messages.length}',
                                WaterColors.aqua,
                                Icons.water_drop_outlined,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _statCard(
                                'Needs action',
                                '${_countStatus('new') + _countStatus('investigating')}',
                                WaterColors.amber,
                                Icons.priority_high_outlined,
                              ),
                              const SizedBox(width: 10),
                              _statCard(
                                'Resolved',
                                '${_countStatus('resolved')}',
                                WaterColors.green,
                                Icons.verified_outlined,
                              ),
                            ],
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'Review queue',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _filters.map((filter) {
                              final active = _filter == filter;
                              final label = filter == 'all'
                                  ? 'All reports'
                                  : filter;
                              return ChoiceChip(
                                label: Text('$label (${_countStatus(filter)})'),
                                selected: active,
                                onSelected: (_) =>
                                    setState(() => _filter = filter),
                                selectedColor: WaterColors.amber,
                                labelStyle: TextStyle(
                                  color: active
                                      ? WaterColors.abyss
                                      : WaterColors.ink,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                                side: BorderSide(
                                  color: active
                                      ? WaterColors.amber
                                      : WaterColors.line.withOpacity(0.7),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          if (visible.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No reports match this filter.'),
                              ),
                            )
                          else
                            ...visible.map(_messageCard),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
