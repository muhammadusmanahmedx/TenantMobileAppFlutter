import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String _cloudName = 'dshjm6hcx';
  static const String _apiKey = '293354623852811';
  static const String _apiSecret = 'If4EKfpWvF4oCFDRRJFafXZHmbs';
  static const String _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  /// Upload an image to Cloudinary and return the secure URL
  /// Supports both web and mobile platforms
  Future<String?> uploadImage(
    dynamic imageFile,
    String folder,
    String fileName,
  ) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final signature = _generateSignature(timestamp, folder, fileName);

      http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse(_uploadUrl),
      );

      if (kIsWeb) {
        // Web: imageFile is XFile or Uint8List
        if (imageFile is XFile) {
          final bytes = await imageFile.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: fileName + '.jpg',
            ),
          );
        } else if (imageFile is Uint8List) {
          request.files.add(
            http.MultipartFile.fromBytes(
              'file',
              imageFile,
              filename: fileName + '.jpg',
            ),
          );
        } else {
          print('❌ Invalid image file type for web');
          return null;
        }
      } else {
        // Mobile: imageFile is File
        if (imageFile is File) {
          request.files.add(
            await http.MultipartFile.fromPath('file', imageFile.path),
          );
        } else {
          print('❌ Invalid image file type for mobile');
          return null;
        }
      }

      request.fields['api_key'] = _apiKey;
      request.fields['timestamp'] = timestamp;
      request.fields['signature'] = signature;
      request.fields['folder'] = folder;
      request.fields['public_id'] = fileName;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final secureUrl = jsonResponse['secure_url'] as String;
        print('✅ Image uploaded to Cloudinary: $secureUrl');
        return secureUrl;
      } else {
        print('❌ Cloudinary upload failed: ${response.statusCode}');
        print('Response: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Error uploading to Cloudinary: $e');
      return null;
    }
  }

  /// Generate signature for Cloudinary upload
  String _generateSignature(String timestamp, String folder, String publicId) {
    // For basic uploads, we can use a simple signature
    // In production, you might want to use a more secure approach
    final stringToSign =
        'folder=$folder&public_id=$publicId&timestamp=$timestamp$_apiSecret';
    return _sha1Hash(stringToSign);
  }

  /// Generate SHA1 hash for signature
  String _sha1Hash(String input) {
    final bytes = utf8.encode(input);
    final digest = sha1.convert(bytes);
    return digest.toString();
  }

  /// Upload user profile image
  Future<String?> uploadProfileImage(dynamic imageFile, String userId) async {
    return uploadImage(imageFile, 'tenantapp/profiles', 'profile_$userId');
  }

  /// Upload CNIC front image
  Future<String?> uploadCnicFrontImage(dynamic imageFile, String userId) async {
    return uploadImage(imageFile, 'tenantapp/cnic', 'cnic_front_$userId');
  }

  /// Upload CNIC back image
  Future<String?> uploadCnicBackImage(dynamic imageFile, String userId) async {
    return uploadImage(imageFile, 'tenantapp/cnic', 'cnic_back_$userId');
  }
}
