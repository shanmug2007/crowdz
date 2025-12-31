import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Crowdz',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const AuthWrapper(),
    );
  }
}

// ==========================================
// 1. AUTH WRAPPER (Auto-Login System)
// ==========================================
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return CrowdMonitorScreen(userId: snapshot.data!.email!);
        }
        return const LoginScreen();
      },
    );
  }
}

// ==========================================
// 2. LOGIN SCREEN
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  bool _isLoading = false;

  void _loginUser() async {
    String email = _emailController.text.trim();
    String password = _passController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter Email and Password")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      String message = "Login Failed";
      if (e.code == 'user-not-found') message = "No user found.";
      if (e.code == 'wrong-password') message = "Wrong password.";
      if (e.code == 'invalid-credential')
        message = "Invalid email or password.";
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _forgotPassword() {
    showDialog(
      context: context,
      builder: (context) {
        TextEditingController resetEmailController = TextEditingController();
        return AlertDialog(
          title: const Text("Reset Password"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Enter your email. Google will send a reset link."),
              const SizedBox(height: 10),
              TextField(
                controller: resetEmailController,
                decoration: const InputDecoration(
                  labelText: "Email Address",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                String email = resetEmailController.text.trim();
                Navigator.pop(context);
                if (email.isNotEmpty) {
                  try {
                    await FirebaseAuth.instance.sendPasswordResetEmail(
                      email: email,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Reset Link Sent! Check Spam."),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {}
                }
              },
              child: const Text("Send Link"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shield, size: 80, color: Colors.blue),
              const SizedBox(height: 10),
              const Text(
                "CROWDZ",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "Email Address",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Password",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _forgotPassword,
                  child: const Text(
                    "Forgot Password?",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _loginUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text(
                          "LOGIN",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SignUpScreen()),
                ),
                child: const Text("New User? Create Account"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 3. SIGN UP SCREEN
// ==========================================
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  bool _showPassword = false;
  bool _isLoading = false;

  void _createAccount() async {
    String name = _nameController.text.trim();
    String email = _emailController.text.trim();
    String pass = _passController.text.trim();
    String confirm = _confirmPassController.text.trim();

    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("All fields are required")));
      return;
    }
    if (pass != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password must be at least 6 characters"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: pass);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'name': name,
            'email': email,
            'created_at': FieldValue.serverTimestamp(),
          });

      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String msg = "Sign Up Failed";
      if (e.code == 'email-already-in-use') msg = "Email already in use.";
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Account")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const Text(
              "Join Crowdz",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: "Full Name",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: "Email Address",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _passController,
              obscureText: !_showPassword,
              decoration: const InputDecoration(
                labelText: "New Password",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _confirmPassController,
              obscureText: !_showPassword,
              decoration: const InputDecoration(
                labelText: "Confirm Password",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            Row(
              children: [
                Checkbox(
                  value: _showPassword,
                  onChanged: (v) => setState(() => _showPassword = v!),
                ),
                const Text("Show Password"),
              ],
            ),
            const SizedBox(height: 30),
            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _createAccount,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text(
                        "CREATE ACCOUNT",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 4. MAP SCREEN (COMPLETE)
// ==========================================
class CrowdMonitorScreen extends StatefulWidget {
  final String userId;
  const CrowdMonitorScreen({required this.userId, super.key});

  @override
  State<CrowdMonitorScreen> createState() => _CrowdMonitorScreenState();
}

class _CrowdMonitorScreenState extends State<CrowdMonitorScreen> {
  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  Circle? _targetCircle;
  Circle? _mySelfCircle;

  String _userName = "User";
  String _placeName = "Live Monitor Active";
  String _crowdStatus = "Scanning...";
  Color _statusColor = Colors.grey;
  int _activeUsersFound = 0;
  bool _isLoading = false;
  DateTime? _lastAlertTime;

  final double _safetyRadius = 70;
  final double _searchRadius = 120;

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    _initNotifications();
    _startUploadingMyLocation();
  }

  // --- Center Map on User ---
  Future<void> _centerMapOnUser() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          16.5,
        ),
      );
    } catch (e) {
      debugPrint("Error getting location: $e");
    }
  }

  void _fetchUserName() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) setState(() => _userName = doc.get('name'));
    }
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  void _initNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );
    await _notificationsPlugin.initialize(initSettings);
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'crowd_alerts',
      'High Density Alerts',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  void _refreshMapCircles() {
    if (!mounted) return;
    setState(() {
      _circles = {};
      if (_targetCircle != null) _circles.add(_targetCircle!);
      if (_mySelfCircle != null) _circles.add(_mySelfCircle!);
    });
  }

  void _startUploadingMyLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      FirebaseFirestore.instance
          .collection('active_users')
          .doc(widget.userId)
          .set({
            'lat': position.latitude,
            'lng': position.longitude,
            'last_seen': FieldValue.serverTimestamp(),
          });

      // --- BLUE CIRCLE AROUND YOU ---
      _mySelfCircle = Circle(
        circleId: const CircleId("me_circle"),
        center: LatLng(position.latitude, position.longitude),
        radius: _safetyRadius,
        fillColor: Colors.blue.withOpacity(0.15), // Blue Fill
        strokeColor: Colors.blue, // Blue Border
        strokeWidth: 2,
      );

      _refreshMapCircles();
      _checkSurroundingsForDanger(
        LatLng(position.latitude, position.longitude),
      );
    });
  }

  void _checkSurroundingsForDanger(LatLng centerPos) async {
    QuerySnapshot snapshot = await FirebaseFirestore.instance
        .collection('active_users')
        .get();
    int count = 0;
    for (var doc in snapshot.docs) {
      if (doc.id == widget.userId) continue;
      final data = doc.data() as Map<String, dynamic>;
      if (!data.containsKey('lat') || !data.containsKey('lng')) continue;
      if (Geolocator.distanceBetween(
            centerPos.latitude,
            centerPos.longitude,
            data['lat'],
            data['lng'],
          ) <=
          _safetyRadius) {
        count++;
      }
    }
    if (count >= 100) _showDangerAlert(count);
  }

  Future<void> _showDangerAlert(int count) async {
    if (_lastAlertTime != null &&
        DateTime.now().difference(_lastAlertTime!).inMinutes < 5)
      return;
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'crowd_alerts',
          'High Density Alerts',
          importance: Importance.max,
          priority: Priority.high,
          color: Colors.red,
          enableVibration: true,
        );
    await _notificationsPlugin.show(
      0,
      '⚠️ HIGH CROWD DENSITY',
      'Over $count people detected nearby.',
      const NotificationDetails(android: androidDetails),
    );
    _lastAlertTime = DateTime.now();
  }

  Future<void> _analyzeCrowdAtTarget(LatLng targetPos, String name) async {
    setState(() {
      _isLoading = true;
      _placeName = name;
      _markers = {
        Marker(markerId: const MarkerId("target"), position: targetPos),
      };
      _targetCircle = Circle(
        circleId: const CircleId("target_circle"),
        center: targetPos,
        radius: _searchRadius,
        fillColor: Colors.grey.withOpacity(0.2),
        strokeColor: Colors.grey,
        strokeWidth: 2,
      );
      _refreshMapCircles();
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('active_users')
          .get();
      int count = 0;
      for (var doc in snapshot.docs) {
        if (doc.id == widget.userId) continue;
        final data = doc.data() as Map<String, dynamic>;
        if (!data.containsKey('lat')) continue;
        if (Geolocator.distanceBetween(
              targetPos.latitude,
              targetPos.longitude,
              data['lat'],
              data['lng'],
            ) <=
            _searchRadius) {
          count++;
        }
      }
      if (mounted) _updateUIWithResult(count);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateUIWithResult(int count) {
    String status;
    Color color;
    if (count == 0) {
      status = "Empty Area";
      color = Colors.green;
    } else if (count < 50) {
      status = "Low Traffic";
      color = Colors.blue;
    } else if (count < 100) {
      status = "Moderate Crowd";
      color = Colors.orange;
    } else {
      status = "HIGH DENSITY WARNING";
      color = Colors.red;
    }

    setState(() {
      _activeUsersFound = count;
      _crowdStatus = status;
      _statusColor = color;
      _isLoading = false;
      _targetCircle = Circle(
        circleId: const CircleId("target_circle"),
        center: _targetCircle!.center,
        radius: _searchRadius,
        fillColor: color.withOpacity(0.15),
        strokeColor: color,
        strokeWidth: 2,
      );
      _refreshMapCircles();
    });
  }

  Future<void> _searchPlace(String query) async {
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    final url =
        "https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1";
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'CrowdzApp/1.0'},
      );
      final data = json.decode(response.body);
      if (data.isNotEmpty) {
        final lat = double.parse(data[0]["lat"]);
        final lng = double.parse(data[0]["lon"]);
        final name = data[0]["display_name"].split(",")[0];
        LatLng pos = LatLng(lat, lng);
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(pos, 16.5));
        _analyzeCrowdAtTarget(pos, name);
      }
    } catch (e) {}
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(11.9416, 79.8083),
              zoom: 15,
            ),
            markers: _markers,
            circles: _circles,
            onMapCreated: (c) => _mapController = c,
            onTap: (pos) => _analyzeCrowdAtTarget(pos, "Pinned Location"),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search place...",
                      border: InputBorder.none,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () => _searchPlace(_searchController.text),
                      ),
                    ),
                    onSubmitted: (val) => _searchPlace(val),
                  ),
                ),
              ),
            ),
          ),

          // LOGOUT BUTTON (Left)
          Positioned(
            top: 100,
            left: 16,
            child: SafeArea(
              child: FloatingActionButton(
                mini: true,
                heroTag: "logout",
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                onPressed: _signOut,
                child: const Icon(Icons.logout),
              ),
            ),
          ),

          // --- MY LOCATION BUTTON (Right, White with Target Icon) ---
          Positioned(
            top: 100,
            right: 16,
            child: SafeArea(
              child: FloatingActionButton(
                mini: true,
                heroTag: "recenter",
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                onPressed: _centerMapOnUser,
                child: const Icon(Icons.my_location),
              ),
            ),
          ),

          // BOTTOM PANEL
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _placeName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people, color: _statusColor, size: 28),
                        const SizedBox(width: 10),
                        Text(
                          "$_activeUsersFound Users",
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _crowdStatus,
                      style: TextStyle(
                        color: _statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      "Logged in as: $_userName",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
