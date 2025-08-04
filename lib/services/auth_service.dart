import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:math';
import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';

class User {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final DateTime? createdAt;
  
  User({
    required this.id, 
    required this.email, 
    required this.name,
    this.phone,
    this.createdAt,
  });
  
  String get $id => id;
  
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['\$id'] ?? json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'],
      createdAt: json['\$createdAt'] != null 
          ? DateTime.tryParse(json['\$createdAt'])
          : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}

class AuthError {
  final String message;
  final String code;
  
  AuthError(this.message, this.code);
  
  static AuthError fromResponse(String responseBody) {
    try {
      final json = jsonDecode(responseBody);
      return AuthError(
        json['message'] ?? 'Unknown error occurred',
        json['code']?.toString() ?? 'unknown',
      );
    } catch (e) {
      return AuthError('Network error occurred', 'network_error');
    }
  }
}

class AuthService {
  static const String _endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String _projectId = '689062b70023c58f6846';
  static User? _currentUser;
  static String? _sessionId;
  static http.Client? _httpClient;
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // Instance methods for ease of use
  Future<User?> signUpInstance(String email, String password, String name, {String? phone}) => 
      signUp(email, password, name, phone: phone);
  Future<User?> loginInstance(String email, String password) => login(email, password);
  Future<void> logoutInstance() => logout();
  Future<User?> getUserInstance() => getUser();
  Future<bool> isLoggedInInstance() => isLoggedIn();
  User? get currentUserInstance => currentUser;
  String? get sessionIdInstance => sessionId;

  // Get HTTP client with SSL handling
  static http.Client _getHttpClient() {
    if (_httpClient != null) return _httpClient!;
    
    final httpClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // Accept certificates for Appwrite cloud and common SSL issues
        return host.contains('appwrite.io') || host.contains('cloud.appwrite.io');
      }
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 15);
    
    _httpClient = IOClient(httpClient);
    return _httpClient!;
  }

  // Check network connectivity
  Future<bool> _isConnected() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  // Generate secure random user ID
  String _generateUserId() {
    final random = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(20, (index) => chars[random.nextInt(chars.length)]).join();
  }

  Future<User?> signUp(
    String email,
    String password,
    String name, {
    String? phone,
  }) async {
    try {
      if (!await _isConnected()) {
        throw AuthError('No internet connection', 'network_error');
      }

      final userId = _generateUserId();
      final client = _getHttpClient();
      final response = await client.post(
        Uri.parse('$_endpoint/account'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
        },
        body: jsonEncode({
          'userId': userId,
          'email': email,
          'password': password,
          'name': name,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return User.fromJson(data);
      } else {
        throw AuthError.fromResponse(response.body);
      }
    } catch (e) {
      if (e is AuthError) rethrow;
      throw AuthError('Registration failed: ${e.toString()}', 'signup_error');
    }
  }

  Future<User?> login(
    String email,
    String password,
  ) async {
    try {
      if (!await _isConnected()) {
        throw AuthError('Please check your internet connection', 'network_error');
      }

      final client = _getHttpClient();
      
      // Create session with Appwrite
      print('Creating session for email: $email');
      final sessionResponse = await client.post(
        Uri.parse('$_endpoint/account/sessions/email'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      print('Session response status: ${sessionResponse.statusCode}');
      
      if (sessionResponse.statusCode == 201) {
        final sessionData = jsonDecode(sessionResponse.body);
        _sessionId = sessionData['\$id'];
        print('Session created successfully: $_sessionId');
        
        // Save session securely
        await _secureStorage.write(key: 'session_id', value: _sessionId!);
        await _secureStorage.write(key: 'user_email', value: email);
        
        // Attempt to get user data with retry mechanism
        for (int attempt = 1; attempt <= 3; attempt++) {
          try {
            print('Fetching user profile - attempt $attempt');
            final userResponse = await client.get(
              Uri.parse('$_endpoint/account'),
              headers: {
                'Content-Type': 'application/json',
                'X-Appwrite-Project': _projectId,
                'X-Appwrite-Session': _sessionId!,
              },
            ).timeout(const Duration(seconds: 10));
            
            print('User profile response status: ${userResponse.statusCode}');
            
            if (userResponse.statusCode == 200) {
              final userData = jsonDecode(userResponse.body);
              print('User data received: ${userData['name'] ?? 'Unknown'}');
              _currentUser = User.fromJson(userData);
              
              // Store user data securely
              await _secureStorage.write(key: 'user_data', value: jsonEncode(userData));
              
              return _currentUser;
            } else {
              final errorDetail = userResponse.body;
              print('Failed to fetch user profile: HTTP ${userResponse.statusCode}, Response: $errorDetail');
              
              // On last attempt, throw error
              if (attempt == 3) {
                // Create a basic user object from session data if available
                final basicUser = User(
                  id: sessionData['userId'] ?? 'unknown',
                  email: email,
                  name: email.split('@').first, // Use email prefix as name
                );
                _currentUser = basicUser;
                
                // Store basic user data
                await _secureStorage.write(key: 'user_data', value: jsonEncode(basicUser.toJson()));
                
                print('Using basic user profile as fallback');
                return _currentUser;
              }
            }
          } catch (e) {
            print('Attempt $attempt failed: $e');
            if (attempt == 3) {
              // Create a basic user object as fallback
              final basicUser = User(
                id: sessionData['userId'] ?? 'unknown',
                email: email,
                name: email.split('@').first,
              );
              _currentUser = basicUser;
              
              // Store basic user data
              await _secureStorage.write(key: 'user_data', value: jsonEncode(basicUser.toJson()));
              
              print('Using basic user profile as fallback after all attempts failed');
              return _currentUser;
            }
            
            // Wait before retry
            await Future.delayed(Duration(seconds: attempt));
          }
        }
      } else {
        final error = AuthError.fromResponse(sessionResponse.body);
        print('Session creation failed: ${error.message}');
        if (error.code == '401') {
          throw AuthError('Invalid email or password. Please check your credentials.', 'invalid_credentials');
        }
        throw error;
      }
    } catch (e) {
      print('Login error: $e');
      if (e is AuthError) rethrow;
      if (e is TimeoutException) {
        throw AuthError('Request timed out. Please check your connection and try again.', 'timeout_error');
      }
      throw AuthError('Login failed. Please try again later.', 'login_error');
    }
    
    return null;
  }

  Future<void> logout() async {
    try {
      if (_sessionId != null) {
        final client = _getHttpClient();
        await client.delete(
          Uri.parse('$_endpoint/account/sessions/$_sessionId'),
          headers: {
            'Content-Type': 'application/json',
            'X-Appwrite-Project': _projectId,
            'X-Appwrite-Session': _sessionId!,
          },
        ).timeout(const Duration(seconds: 5));
      }
    } catch (e) {
      print('Error during logout: $e');
    } finally {
      // Always clear local data
      _currentUser = null;
      _sessionId = null;
      
      await _secureStorage.deleteAll();
    }
  }

  Future<User?> getUser() async {
    try {
      if (_currentUser != null) return _currentUser;
      
      // Try to restore session from secure storage
      _sessionId = await _secureStorage.read(key: 'session_id');
      final userDataJson = await _secureStorage.read(key: 'user_data');
      
      if (_sessionId != null && userDataJson != null) {
        // Try to use cached user data first
        try {
          final userData = jsonDecode(userDataJson);
          _currentUser = User.fromJson(userData);
          
          // Verify session is still valid
          final client = _getHttpClient();
          final response = await client.get(
            Uri.parse('$_endpoint/account'),
            headers: {
              'Content-Type': 'application/json',
              'X-Appwrite-Project': _projectId,
              'X-Appwrite-Session': _sessionId!,
            },
          ).timeout(const Duration(seconds: 5));
          
          if (response.statusCode == 200) {
            return _currentUser;
          } else {
            // Session expired, clear data
            await logout();
          }
        } catch (e) {
          // Invalid cached data, clear it
          await logout();
        }
      }
      
      return null;
    } catch (e) {
      print('Get User Error: $e');
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    final user = await getUser();
    return user != null;
  }

  User? get currentUser => _currentUser;
  String? get sessionId => _sessionId;
}
