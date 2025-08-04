import 'package:http/http.dart' as http;
import 'dart:convert';

void main() async {
  const String endpoint = 'https://fra.cloud.appwrite.io/v1';
  const String projectId = '689062b70023c58f6846';
  
  print('Testing Appwrite connection...');
  
  try {
    // Test basic connectivity to Appwrite
    final response = await http.get(
      Uri.parse('$endpoint/health'),
      headers: {
        'X-Appwrite-Project': projectId,
      },
    ).timeout(const Duration(seconds: 10));
    
    print('Health check status: ${response.statusCode}');
    print('Health check body: ${response.body}');
    
    // Test project endpoint
    final projectResponse = await http.get(
      Uri.parse('$endpoint/projects/$projectId'),
      headers: {
        'X-Appwrite-Project': projectId,
      },
    ).timeout(const Duration(seconds: 10));
    
    print('Project check status: ${projectResponse.statusCode}');
    print('Project check body: ${projectResponse.body}');
    
  } catch (e) {
    print('Connection error: $e');
  }
}
