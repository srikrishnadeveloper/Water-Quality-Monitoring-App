import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'registration_page.dart';
import 'home_page.dart';
import 'admin_page.dart';
import '../services/user_storage_service.dart';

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
  String _selectedRole = 'user'; // 'user' or 'admin'
  static const _demoMode = String.fromEnvironment('WATER_DEMO') == 'true';

  @override
  void initState() {
    super.initState();
    if (_demoMode) {
      _emailController.text = 'demo@water.local';
      _passwordController.text = 'demo123';
    }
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
          // Set current user
          await UserStorageService.setCurrentUser(user);

          // Login successful
          String roleText = _selectedRole == 'admin' ? 'Admin' : 'User';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$roleText login successful! Welcome back, ${user['name']}',
              ),
              backgroundColor: _selectedRole == 'admin'
                  ? Colors.orange
                  : Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );

          // Clear form
          _emailController.clear();
          _passwordController.clear();

          // Navigate based on role
          await Future.delayed(const Duration(seconds: 1));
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

    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: compactHeight ? 20.0 : 32.0,
              vertical: compactHeight ? 8.0 : 24.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!compactHeight) ...[
                    const SizedBox(height: 24),

                    // App Logo/Title
                    Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade600,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.water_drop,
                        size: 80,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 50),

                    const Text(
                      'Welcome Back',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Sign in to your account',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (_demoMode)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 36),
                        child: Text(
                          'Demo build · password demo123',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 28),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade600,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.24),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.water_drop,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Welcome Back',
                                style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              Text(
                                _demoMode
                                    ? 'Sign in · demo password demo123'
                                    : 'Sign in to your account',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Role Selection Cards
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectRole('user'),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: EdgeInsets.all(compactHeight ? 8 : 20),
                            decoration: BoxDecoration(
                              color: _selectedRole == 'user'
                                  ? Colors.blue.shade600
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _selectedRole == 'user'
                                    ? Colors.blue.shade600
                                    : Colors.grey.shade300,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.person,
                                  size: compactHeight ? 24 : 40,
                                  color: _selectedRole == 'user'
                                      ? Colors.white
                                      : Colors.blue.shade600,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'User',
                                  style: TextStyle(
                                    fontSize: compactHeight ? 14 : 16,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedRole == 'user'
                                        ? Colors.white
                                        : Colors.blue.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectRole('admin'),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: EdgeInsets.all(compactHeight ? 8 : 20),
                            decoration: BoxDecoration(
                              color: _selectedRole == 'admin'
                                  ? Colors.orange.shade600
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _selectedRole == 'admin'
                                    ? Colors.orange.shade600
                                    : Colors.grey.shade300,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.admin_panel_settings,
                                  size: compactHeight ? 24 : 40,
                                  color: _selectedRole == 'admin'
                                      ? Colors.white
                                      : Colors.orange.shade600,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Admin',
                                  style: TextStyle(
                                    fontSize: compactHeight ? 14 : 16,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedRole == 'admin'
                                        ? Colors.white
                                        : Colors.orange.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compactHeight ? 14 : 28),

                  // Login Form
                  Card(
                    elevation: 12,
                    shadowColor: Colors.black.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(compactHeight ? 18.0 : 32.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // Email Field
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'Email Address',
                                labelStyle: const TextStyle(fontSize: 16),
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                  size: 24,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: _selectedRole == 'admin'
                                        ? Colors.orange.shade600
                                        : Colors.blue.shade600,
                                    width: 2,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: compactHeight ? 12 : 20,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your email';
                                }
                                if (!value.contains('@')) {
                                  return 'Please enter a valid email';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: compactHeight ? 12 : 24),

                            // Password Field
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                labelStyle: const TextStyle(fontSize: 16),
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  size: 24,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 24,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: _selectedRole == 'admin'
                                        ? Colors.orange.shade600
                                        : Colors.blue.shade600,
                                    width: 2,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: compactHeight ? 12 : 20,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your password';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: compactHeight ? 6 : 16),

                            // Forgot Password
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Forgot password feature coming soon!',
                                      ),
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: _selectedRole == 'admin'
                                      ? Colors.orange.shade600
                                      : Colors.blue.shade600,
                                  padding: compactHeight
                                      ? EdgeInsets.zero
                                      : null,
                                  minimumSize: compactHeight
                                      ? const Size(0, 24)
                                      : null,
                                  tapTargetSize: compactHeight
                                      ? MaterialTapTargetSize.shrinkWrap
                                      : MaterialTapTargetSize.padded,
                                ),
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    fontSize: compactHeight ? 13 : 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: compactHeight ? 6 : 24),

                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              height: compactHeight ? 42 : 56,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _selectedRole == 'admin'
                                      ? Colors.orange.shade600
                                      : Colors.blue.shade600,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 4,
                                  shadowColor:
                                      (_selectedRole == 'admin'
                                              ? Colors.orange
                                              : Colors.blue)
                                          .withOpacity(0.3),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        'Login as ${_selectedRole == 'admin' ? 'Admin' : 'User'}',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Debug: Show stored users (remove in production)
                  if (kDebugMode)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _showStoredUsers,
                            icon: const Icon(Icons.storage, size: 16),
                            label: const Text('View Users'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _clearAllUsers,
                            icon: const Icon(Icons.clear_all, size: 16),
                            label: const Text('Clear All'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Sign Up Link
                  Container(
                    padding: EdgeInsets.symmetric(
                      vertical: compactHeight ? 6 : 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RegistrationPage(
                                  selectedRole: _selectedRole,
                                ),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: _selectedRole == 'admin'
                                ? Colors.orange.shade600
                                : Colors.blue.shade600,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: compactHeight ? 8 : 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
