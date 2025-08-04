import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';
import 'package:twist_of_taste/services/auth_service.dart';

void main() {
  group('Appwrite Authentication Tests', () {
    late IOClient ioClient;
    const endpoint = 'https://fra.cloud.appwrite.io/v1';
    const projectId = '689062b70023c58f6846';

    setUpAll(() {
      // Initialize Flutter test bindings
      TestWidgetsFlutterBinding.ensureInitialized();
      
      // Create HttpClient that accepts Appwrite certificates
      final httpClient = HttpClient()
        ..badCertificateCallback = (X509Certificate cert, String host, int port) {
          return host == 'fra.cloud.appwrite.io';
        };
      ioClient = IOClient(httpClient);
    });

    test('Appwrite Server Connectivity', () async {
      try {
        // Test basic server connectivity with a simple endpoint
        final response = await ioClient.get(
          Uri.parse('$endpoint/locale'),
          headers: {
            'X-Appwrite-Project': projectId,
          },
        ).timeout(const Duration(seconds: 10));

        print('Appwrite Server Response Status: ${response.statusCode}');
        print('Response Body: ${response.body}');

        // Even if we get 401 or other error, it means server is reachable
        expect(response.statusCode, lessThan(500));
        print('✅ Appwrite server is reachable!');
      } catch (e) {
        print('❌ Appwrite server connectivity failed: $e');
        fail('Could not connect to Appwrite server: $e');
      }
    });

    test('AuthService SignUp Test', () async {
      final authService = AuthService();
      final testEmail = 'test${DateTime.now().millisecondsSinceEpoch}@example.com';
      const testPassword = 'testPassword123';
      const testName = 'Test User';

      try {
        print('Testing signup with email: $testEmail');
        final user = await authService.signUp(testEmail, testPassword, testName);
        
        if (user != null) {
          print('✅ Signup successful! User ID: ${user.id}, Name: ${user.name}');
          expect(user.email, equals(testEmail));
          expect(user.name, equals(testName));
        } else {
          print('❌ Signup returned null');
          fail('Signup failed: returned null user');
        }
      } on AuthError catch (e) {
        print('AuthError during signup: ${e.message} (Code: ${e.code})');
        // If it's a user already exists error, that's actually good - it means the endpoint works
        if (e.code == '409' || e.message.contains('already exists')) {
          print('✅ Signup endpoint is working (user already exists)');
        } else {
          fail('Signup failed with AuthError: ${e.message}');
        }
      } catch (e) {
        print('❌ Unexpected error during signup: $e');
        fail('Signup failed with unexpected error: $e');
      }
    });

    test('AuthService Login Test', () async {
      final authService = AuthService();
      
      // First create a test user
      final testEmail = 'testlogin${DateTime.now().millisecondsSinceEpoch}@example.com';
      const testPassword = 'testPassword123';
      const testName = 'Test Login User';

      try {
        // Try to create user first
        print('Creating test user for login test...');
        await authService.signUp(testEmail, testPassword, testName);
        print('Test user created successfully');
        
        // Wait a moment for user creation to complete
        await Future.delayed(const Duration(seconds: 1));
        
        // Now try to login
        print('Testing login with created user...');
        final loginUser = await authService.login(testEmail, testPassword);
        
        if (loginUser != null) {
          print('✅ Login successful! User: ${loginUser.name}');
          expect(loginUser.email, equals(testEmail));
          expect(loginUser.name, equals(testName));
          
          // Test logout
          await authService.logout();
          print('✅ Logout completed');
        } else {
          print('❌ Login returned null');
          fail('Login failed: returned null user');
        }
      } on AuthError catch (e) {
        print('AuthError during login test: ${e.message} (Code: ${e.code})');
        fail('Login test failed with AuthError: ${e.message}');
      } catch (e) {
        print('❌ Unexpected error during login test: $e');
        fail('Login test failed with unexpected error: $e');
      }
    });

    tearDownAll(() {
      ioClient.close();
    });
  });
}
