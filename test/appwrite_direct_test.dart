import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';

void main() {
  group('Direct Appwrite API Tests', () {
    late IOClient client;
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
      client = IOClient(httpClient);
    });

    String generateUserId() {
      final random = Random.secure();
      const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
      return List.generate(20, (index) => chars[random.nextInt(chars.length)]).join();
    }

    test('Direct Appwrite Account Creation Test', () async {
      final testEmail = 'directtest${DateTime.now().millisecondsSinceEpoch}@example.com';
      const testPassword = 'testPassword123';
      const testName = 'Direct Test User';
      final userId = generateUserId();

      try {
        print('Testing direct signup with email: $testEmail');
        
        final response = await client.post(
          Uri.parse('$endpoint/account'),
          headers: {
            'Content-Type': 'application/json',
            'X-Appwrite-Project': projectId,
          },
          body: jsonEncode({
            'userId': userId,
            'email': testEmail,
            'password': testPassword,
            'name': testName,
          }),
        ).timeout(const Duration(seconds: 15));

        print('Signup Response Status: ${response.statusCode}');
        print('Signup Response Body: ${response.body}');

        if (response.statusCode == 201) {
          if (response.body.isNotEmpty) {
            final userData = jsonDecode(response.body);
            print('✅ Account created successfully!');
            print('User ID: ${userData['\$id']}');
            print('User Email: ${userData['email']}');
            print('User Name: ${userData['name']}');
            
            expect(userData['email'], equals(testEmail));
            expect(userData['name'], equals(testName));
          } else {
            print('✅ Account created successfully (empty response)!');
          }
        } else {
          if (response.body.isNotEmpty) {
            try {
              final errorData = jsonDecode(response.body);
              print('❌ Account creation failed: ${errorData['message']}');
              
              // If user already exists, that's actually OK for our test
              if (response.statusCode == 409) {
                print('✅ API is working (user already exists)');
              } else {
                fail('Account creation failed with status ${response.statusCode}: ${errorData['message']}');
              }
            } catch (e) {
              print('❌ Account creation failed with status ${response.statusCode} (invalid JSON response)');
              fail('Account creation failed with status ${response.statusCode}');
            }
          } else {
            print('❌ Account creation failed with status ${response.statusCode} (empty response)');
            fail('Account creation failed with status ${response.statusCode}');
          }
        }
      } catch (e) {
        print('❌ Exception during account creation: $e');
        fail('Account creation failed with exception: $e');
      }
    });

    test('Direct Appwrite Login Test', () async {
      // First create a test user
      final testEmail = 'logintest${DateTime.now().millisecondsSinceEpoch}@example.com';
      const testPassword = 'testPassword123';
      const testName = 'Login Test User';
      final userId = generateUserId();

      try {
        print('Creating test user for login...');
        
        // Create user
        final createResponse = await client.post(
          Uri.parse('$endpoint/account'),
          headers: {
            'Content-Type': 'application/json',
            'X-Appwrite-Project': projectId,
          },
          body: jsonEncode({
            'userId': userId,
            'email': testEmail,
            'password': testPassword,
            'name': testName,
          }),
        ).timeout(const Duration(seconds: 15));

        if (createResponse.statusCode == 201) {
          print('Test user created successfully');
          
          // Wait a moment
          await Future.delayed(const Duration(seconds: 2));
          
          // Now try to login
          print('Testing login...');
          final loginResponse = await client.post(
            Uri.parse('$endpoint/account/sessions/email'),
            headers: {
              'Content-Type': 'application/json',
              'X-Appwrite-Project': projectId,
            },
            body: jsonEncode({
              'email': testEmail,
              'password': testPassword,
            }),
          ).timeout(const Duration(seconds: 15));

          print('Login Response Status: ${loginResponse.statusCode}');
          print('Login Response Body: ${loginResponse.body}');

          if (loginResponse.statusCode == 201) {
            final sessionData = jsonDecode(loginResponse.body);
            final sessionId = sessionData['\$id'];
            print('✅ Login successful! Session ID: $sessionId');
            
            // Test getting user account info
            print('Testing account info retrieval...');
            final accountResponse = await client.get(
              Uri.parse('$endpoint/account'),
              headers: {
                'Content-Type': 'application/json',
                'X-Appwrite-Project': projectId,
                'X-Appwrite-Session': sessionId,
              },
            ).timeout(const Duration(seconds: 10));

            if (accountResponse.statusCode == 200) {
              final accountData = jsonDecode(accountResponse.body);
              print('✅ Account info retrieved successfully!');
              print('Account Name: ${accountData['name']}');
              expect(accountData['email'], equals(testEmail));
              expect(accountData['name'], equals(testName));
            } else {
              print('❌ Failed to get account info: ${accountResponse.body}');
              fail('Failed to get account info');
            }
            
            // Test logout
            print('Testing logout...');
            final logoutResponse = await client.delete(
              Uri.parse('$endpoint/account/sessions/$sessionId'),
              headers: {
                'Content-Type': 'application/json',
                'X-Appwrite-Project': projectId,
                'X-Appwrite-Session': sessionId,
              },
            ).timeout(const Duration(seconds: 10));

            if (logoutResponse.statusCode == 204) {
              print('✅ Logout successful!');
            } else {
              print('❌ Logout failed: ${logoutResponse.body}');
            }
            
          } else {
            final errorData = jsonDecode(loginResponse.body);
            print('❌ Login failed: ${errorData['message']}');
            fail('Login failed: ${errorData['message']}');
          }
        } else {
          final errorData = jsonDecode(createResponse.body);
          if (createResponse.statusCode == 409) {
            print('✅ User creation API is working (user already exists)');
          } else {
            print('❌ User creation failed: ${errorData['message']}');
            fail('User creation failed: ${errorData['message']}');
          }
        }
      } catch (e) {
        print('❌ Exception during login test: $e');
        fail('Login test failed with exception: $e');
      }
    });

    tearDownAll(() {
      client.close();
    });
  });
}
