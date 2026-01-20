import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';
// import 'package:connectivity_plus/connectivity_plus.dart'; // Temporarily disabled
import '../services/user_storage_service.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic> user;

  const HomePage({Key? key, required this.user}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // Controllers for fields
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _locLoading = false;
  
  // Speech to text functionality
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  bool _speechListening = false;

  // Connectivity - temporarily disabled due to network issues
  // bool _isOffline = false;
  // StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    // Initialize speech to text
    _initializeSpeech();

    // Initialize connectivity - temporarily disabled
    // _initConnectivity();
    // _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
    //   _updateConnectionStatus,
    // );
  }

  @override
  void dispose() {
    _locationController.dispose();
    _phoneController.dispose();
    _dataController.dispose();
    _animationController.dispose();
    // _connectivitySubscription?.cancel(); // Temporarily disabled
    super.dispose();
  }

  // Temporarily disabled connectivity functions
  /*
  Future<void> _initConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      await _updateConnectionStatus(result);
    } catch (e) {
      setState(() => _isOffline = true);
    }
  }

  Future<void> _updateConnectionStatus(List<ConnectivityResult> results) async {
    setState(() {
      _isOffline = results.contains(ConnectivityResult.none);
    });
  }
  */

  // Speech to text functions
  Future<void> _initializeSpeech() async {
    _speechEnabled = await _speechToText.initialize();
    setState(() {});
  }

  Future<void> _startListening() async {
    if (_speechEnabled && !_speechListening) {
      setState(() => _speechListening = true);
      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _dataController.text = result.recognizedWords;
            if (result.finalResult) {
              _speechListening = false;
            }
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
  }

  Future<void> _stopListening() async {
    if (_speechListening) {
      await _speechToText.stop();
      setState(() => _speechListening = false);
    }
  }

  void _showSnack(String message, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color ?? Colors.black87,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _autoFetchLocation() async {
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
        // Fallback to last known position if immediate fetch times out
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
      _animationController.stop();
      _animationController.reset();
      _showSnack('Failed to fetch location: $e', color: Colors.red);
    } finally {
      _animationController.stop();
      _animationController.reset();
      if (mounted) setState(() => _locLoading = false);
    }
  }

  Future<void> _submit() async {
    final loc = _locationController.text.trim();
    final phone = _phoneController.text.trim();
    final data = _dataController.text.trim();
    if (loc.isEmpty || phone.isEmpty || data.isEmpty) {
      _showSnack(
        'Please fill location, phone number, and data.',
        color: Colors.red,
      );
      return;
    }
    // Persist the message so Admin can see it
    final ok = await UserStorageService.saveMessage(
      fromEmail: (widget.user['email'] ?? '').toString(),
      fromName: (widget.user['name'] ?? '').toString(),
      role: (widget.user['role'] ?? '').toString(),
      message: data,
      phone: phone,
      location: loc,
    );
    if (ok) {
      _showSnack(
        'Submitted: Location=$loc, Phone=$phone, Data=$data',
        color: Colors.green,
      );
      // Optionally clear data field after submit
      // setState(() { _dataController.clear(); });
    } else {
      _showSnack('Failed to save message. Please retry.', color: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = widget.user['role'] == 'admin'
        ? Colors.orange.shade600
        : Colors.blue.shade600;
    final backgroundColor = widget.user['role'] == 'admin'
        ? Colors.orange.shade50
        : Colors.blue.shade50;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('Welcome, ${widget.user['name']}'),
        actions: [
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
      body: SafeArea(
        child: Column(
          children: [
            // Offline banner - temporarily disabled
            /*
            if (_isOffline)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: Colors.red.shade100,
                child: Row(
                  children: [
                    Icon(Icons.cloud_off, color: Colors.red.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You are offline. Data will be stored locally.',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            */
            // Main content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Location (manual + auto fetch)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _locationController,
                            style: const TextStyle(fontSize: 16),
                            decoration: InputDecoration(
                              labelText: 'Location',
                              hintText: 'Enter location (lat, lng)',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedBuilder(
                          animation: _animation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _locLoading ? _animation.value : 1.0,
                              child: OutlinedButton.icon(
                                onPressed: _locLoading
                                    ? null
                                    : _autoFetchLocation,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                icon: _locLoading
                                    ? SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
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
                                  'Auto',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Row 2: Phone number (manual)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(fontSize: 16),
                            decoration: InputDecoration(
                              labelText: 'Phone Number',
                              hintText: 'Phone number',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Row 3: Data (manual + auto fill)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _dataController,
                            style: const TextStyle(fontSize: 16),
                            maxLines: 4,
                            minLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Water Quality Data',
                              hintText: 'Enter water quality data or use speech-to-text',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _speechEnabled
                              ? (_speechListening ? _stopListening : _startListening)
                              : null,
                          icon: Icon(
                            _speechListening ? Icons.mic : Icons.mic_none,
                            color: _speechListening 
                                ? Colors.red 
                                : (_speechEnabled ? primaryColor : Colors.grey),
                            size: 18,
                          ),
                          label: Text(
                            _speechListening ? 'Stop' : 'Speech',
                            style: TextStyle(
                              color: _speechListening 
                                  ? Colors.red 
                                  : (_speechEnabled ? primaryColor : Colors.grey),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.send, size: 20),
                        label: const Text('Submit'),
                      ),
                    ),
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
