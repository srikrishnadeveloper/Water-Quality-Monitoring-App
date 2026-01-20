import 'package:flutter/material.dart';
import '../services/user_storage_service.dart';

class AdminPage extends StatefulWidget {
  final Map<String, dynamic> admin;
  const AdminPage({Key? key, required this.admin}) : super(key: key);

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int _usersCount = 0;
  int _messagesCount = 0;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final users = await UserStorageService.getUsersByRole('user');
    final usersCount = users.length;
    final messages = await UserStorageService.getMessages();
    if (!mounted) return;
    setState(() {
      _usersCount = usersCount;
      _messagesCount = messages.length;
      _messages = messages.reversed.toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Colors.orange.shade600;
    final bg = Colors.orange.shade50;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: () {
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
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      _StatCard(
                        label: 'Total Users',
                        value: '$_usersCount',
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Messages',
                        value: '$_messagesCount',
                        color: Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Recent Messages',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (_messages.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No messages yet.'),
                      ),
                    )
                  else
                    ..._messages.map(
                      (m) => Card(
                        child: ListTile(
                          leading: Icon(
                            m['role'] == 'admin'
                                ? Icons.admin_panel_settings
                                : Icons.person,
                            color: m['role'] == 'admin'
                                ? Colors.orange
                                : Colors.blue,
                          ),
                          title: Text(m['message'] ?? ''),
                          subtitle: Text(
                            '${m['fromName'] ?? ''} • ${m['fromEmail'] ?? ''}\n'
                            'Phone: ${m['phone'] ?? '-'}\n'
                            'Location: ${m['location'] ?? '-'}\n'
                            '${m['createdAt'] ?? ''}',
                          ),
                          isThreeLine: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
