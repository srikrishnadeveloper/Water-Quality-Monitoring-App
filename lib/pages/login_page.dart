import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'registration_page.dart';
import 'home_page.dart';
import 'admin_page.dart';
import '../services/user_storage_service.dart';
import '../water_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _demoDataMissing = false;
  bool _restoringDemo = false;
  String _selectedRole = 'user'; // 'user' or 'admin'
  static const _demoMode = String.fromEnvironment('WATER_DEMO') == 'true';

  @override
  void initState() {
    super.initState();
    if (_demoMode) {
      _emailController.text = 'demo@water.local';
      _passwordController.text = 'demo123';
      _checkDemoData();
    }
  }

  Future<void> _checkDemoData() async {
    if (!_demoMode) return;
    final users = await UserStorageService.getUsers();
    final hasReporter = users.any(
      (user) => user['email'] == 'demo@water.local' && user['role'] == 'user',
    );
    final hasOfficer = users.any(
      (user) => user['email'] == 'admin@water.local' && user['role'] == 'admin',
    );
    if (!mounted) return;
    setState(() => _demoDataMissing = !hasReporter || !hasOfficer);
  }

  Future<void> _restoreDemoData() async {
    if (_restoringDemo) return;
    setState(() => _restoringDemo = true);
    await UserStorageService.restoreDemoData();
    await _checkDemoData();
    if (!mounted) return;
    setState(() {
      _restoringDemo = false;
      _emailController.text = _selectedRole == 'admin'
          ? 'admin@water.local'
          : 'demo@water.local';
      _passwordController.text = 'demo123';
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    setState(() {
      _selectedRole = role;
      if (_demoMode) {
        _emailController.text = role == 'admin'
            ? 'admin@water.local'
            : 'demo@water.local';
      }
    });
  }

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Validate login against stored user data
        Map<String, dynamic>? user = await UserStorageService.validateLogin(
          email: _emailController.text.trim().toLowerCase(),
          password: _passwordController.text,
          role: _selectedRole,
        );

        setState(() {
          _isLoading = false;
        });

        if (user != null) {
          // The open route owns session state in memory. No persistent
          // current-user key is written because the app does not restore one.
          // Clear form and continue directly; successful navigation is the feedback.
          _emailController.clear();
          _passwordController.clear();

          if (mounted) {
            if ((_selectedRole) == 'admin') {
              // Admin goes to admin dashboard
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => AdminPage(admin: user)),
              );
            } else {
              // User goes to home page
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => HomePage(user: user)),
              );
            }
          }
        } else {
          // Login failed
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Login failed. Please check your credentials and selected role.\n'
                'Make sure you have registered as ${_selectedRole == 'admin' ? 'an Admin' : 'a User'}.',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Login error. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Debug methods (remove in production)
  void _showStoredUsers() async {
    List<Map<String, dynamic>> users = await UserStorageService.getUsers();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Stored Users (${users.length})'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: users.isEmpty
                ? const Center(child: Text('No users registered yet.'))
                : ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: Icon(
                            user['role'] == 'admin'
                                ? Icons.admin_panel_settings
                                : Icons.person,
                            color: user['role'] == 'admin'
                                ? Colors.orange
                                : Colors.blue,
                          ),
                          title: Text(user['name'] ?? 'Unknown'),
                          subtitle: Text(
                            '${user['email'] ?? 'No email'}\n'
                            'Role: ${user['role'] ?? 'Unknown'}\n'
                            'Password: ••••••••',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _clearAllUsers() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear All Users'),
          content: const Text(
            'Are you sure you want to delete all registered users? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                bool success = await UserStorageService.clearAllUsers();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'All users cleared successfully.'
                            : 'Failed to clear users.',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text(
                'Delete All',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final compactHeight = MediaQuery.sizeOf(context).height < 520;
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final activeColor = _selectedRole == 'admin'
        ? WaterColors.amber
        : WaterColors.aqua;

    Widget roleLane({
      required String role,
      required String title,
      required String subtitle,
      required IconData icon,
      required Color color,
    }) {
      final active = _selectedRole == role;
      return Expanded(
        child: GestureDetector(
          onTap: () => _selectRole(role),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.all(compactHeight ? 10 : 15),
            decoration: BoxDecoration(
              color: active ? color.withOpacity(0.12) : WaterColors.panelSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: active ? color : WaterColors.line.withOpacity(0.72),
                width: active ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: compactHeight ? 34 : 43,
                  height: compactHeight ? 34 : 43,
                  decoration: BoxDecoration(
                    color: active ? color : WaterColors.panelSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: active ? WaterColors.onAccent : color,
                    size: compactHeight ? 20 : 25,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: active ? color : WaterColors.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: compactHeight ? 13.5 : 15,
                        ),
                      ),
                      if (!compactHeight)
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: WaterColors.muted,
                            fontSize: 11.5,
                            height: 1.25,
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

    final formCard = waterPanel(
      padding: EdgeInsets.all(compactHeight ? 16 : 25),
      borderColor: activeColor.withOpacity(0.48),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            waterEyebrow('choose a workspace', activeColor),
            const SizedBox(height: 12),
            Row(
              children: [
                roleLane(
                  role: 'user',
                  title: 'Field reporter',
                  subtitle: 'capture local evidence',
                  icon: Icons.person_pin_circle_outlined,
                  color: WaterColors.aqua,
                ),
                const SizedBox(width: 10),
                roleLane(
                  role: 'admin',
                  title: 'Health officer',
                  subtitle: 'review the shared queue',
                  icon: Icons.health_and_safety_outlined,
                  color: WaterColors.amber,
                ),
              ],
            ),
            SizedBox(height: compactHeight ? 12 : 18),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Please enter your email';
                if (!value.contains('@')) return 'Please enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 13),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Please enter your password';
                if (value.length < 6) return 'Password must be at least 6 characters';
                return null;
              },
            ),
            const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(top: 4, bottom: 2),
                child: Text(
                  'Demo accounts stay on this device.',
                  style: TextStyle(color: WaterColors.dim, fontSize: 12.5),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: compactHeight ? 45 : 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: activeColor,
                  foregroundColor: WaterColors.onAccent,
                ),
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _selectedRole == 'admin'
                            ? Icons.health_and_safety_outlined
                            : Icons.water_drop_outlined,
                      ),
                label: Text(
                  _isLoading
                      ? 'Checking credentials…'
                      : 'Continue as ${_selectedRole == 'admin' ? 'health officer' : 'field reporter'}',
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Don't have an account?",
                  style: TextStyle(color: WaterColors.muted),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RegistrationPage(selectedRole: _selectedRole),
                      ),
                    );
                  },
                  child: const Text('Sign up'),
                ),
              ],
            ),
            if (_demoMode && _demoDataMissing) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _restoringDemo ? null : _restoreDemoData,
                  icon: _restoringDemo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.restore_outlined, size: 18),
                  label: Text(
                    _restoringDemo ? 'Restoring demo data…' : 'Restore demo data',
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 5),
                child: Text(
                  'Erased demo records stay erased until you explicitly restore them.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: WaterColors.dim, fontSize: 12),
                ),
              ),
            ],
            if (kDebugMode)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _showStoredUsers,
                    icon: const Icon(Icons.storage, size: 16),
                    label: const Text('Users'),
                  ),
                  TextButton.icon(
                    onPressed: _clearAllUsers,
                    icon: const Icon(Icons.clear_all, size: 16),
                    label: const Text('Clear'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );

    final hero = Container(
      padding: EdgeInsets.all(wide ? 28 : 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: WaterColors.line.withOpacity(0.45)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE9F7F8), Color(0xFFD9EEF2)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: WaterContours(color: WaterColors.aqua, opacity: wide ? 0.17 : 0.12),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              waterEyebrow('water field evidence'),
              SizedBox(height: compactHeight ? 8 : 18),
              Semantics(
                header: true,
                child: Text(
                  wide ? 'Clear water reports,\neven offline.' : 'Clear water reports, even offline.',
                  style: TextStyle(
                    color: WaterColors.ink,
                    fontSize: compactHeight ? 25 : (wide ? 48 : 34),
                    fontWeight: FontWeight.w900,
                    letterSpacing: wide ? -2.2 : -1.1,
                    height: 0.98,
                  ),
                ),
              ),
              if (!compactHeight) ...[
                const SizedBox(height: 15),
                const Text(
                  'Voice notes, GPS fixes, source context and officer review stay in one device-local water-quality record.',
                  style: TextStyle(color: WaterColors.muted, fontSize: 15.5, height: 1.45),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _HeroProof(icon: Icons.mic_none, label: 'voice transcript'),
                    _HeroProof(icon: Icons.my_location, label: 'GPS fix'),
                    _HeroProof(icon: Icons.cloud_off_outlined, label: 'offline queue'),
                    _HeroProof(icon: Icons.fact_check_outlined, label: 'officer status'),
                  ],
                ),
              ],
              if (_demoMode) ...[
                const SizedBox(height: 12),
                const Text(
                  'Demo build · password demo123',
                  style: TextStyle(color: WaterColors.amber, fontWeight: FontWeight.w800),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: WaterColors.abyss,
      body: Stack(
        children: [
          const Positioned.fill(
            child: WaterContours(color: WaterColors.blue, opacity: 0.055),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 28 : 16,
                  vertical: compactHeight ? 8 : 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 11, child: hero),
                            const SizedBox(width: 24),
                            Expanded(flex: 9, child: formCard),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            hero,
                            const SizedBox(height: 14),
                            formCard,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}


class _HeroProof extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroProof({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: WaterColors.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WaterColors.line.withOpacity(0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: WaterColors.aqua),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: WaterColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
