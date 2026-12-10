import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../core/app_exception.dart';

/// Uploads incident photos to Cloudinary and returns the secure URL.
/// Works on Android, iOS and the web (photos are sent as bytes).
class ImageUploadService {
  ImageUploadService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _cloudName = 'cdcshvd9';
  static const String _uploadPreset = 'campuscare_incidents';
  static const String _folder = 'campuscare/incidents';

  static const int maxBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  ];
  static const Duration _timeout = Duration(seconds: 45);

  /// Returns null when the photo is acceptable, otherwise the reason.
  static String? validate({required String path, required int sizeInBytes}) {
    final dot = path.lastIndexOf('.');
    final extension = dot == -1 ? '' : path.substring(dot + 1).toLowerCase();

    if (extension.isNotEmpty && !allowedExtensions.contains(extension)) {
      return 'Only JPG, PNG, WEBP or HEIC photos can be attached.';
    }
    if (sizeInBytes <= 0) {
      return 'The selected photo appears to be empty. Please choose another.';
    }
    if (sizeInBytes > maxBytes) {
      return 'Photo is larger than 5 MB. Please choose a smaller one.';
    }
    return null;
  }

  Future<String> upload(XFile photo) async {
    final List<int> bytes;
    try {
      bytes = await photo.readAsBytes();
    } catch (_) {
      throw const AppException(
        'The selected photo could not be read. Please pick it again.',
      );
    }

    final name = photo.name.isNotEmpty ? photo.name : photo.path;
    final problem = validate(path: name, sizeInBytes: bytes.length);
    if (problem != null) throw AppException(problem);

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = _folder
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: name.contains('.') ? name : 'incident.jpg',
        ),
      );

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const AppException(
        'Photo upload timed out. Check your connection, or submit without the photo.',
      );
    } on http.ClientException {
      throw const AppException(
        'No internet connection. The photo could not be uploaded.',
      );
    }

    if (response.statusCode != 200) {
      throw AppException(_describeFailure(response));
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AppException('The photo service returned an invalid reply.');
    }

    final url = decoded is Map<String, dynamic> ? decoded['secure_url'] : null;
    if (url is! String || !url.startsWith('https://')) {
      throw const AppException('The photo service did not return a link.');
    }
    return url;
  }

  String _describeFailure(http.Response response) {
    if (response.statusCode >= 500) {
      return 'The photo service is temporarily unavailable. Please try again later.';
    }
    try {
      final body = jsonDecode(response.body);
      final error = body is Map ? body['error'] : null;
      final message = error is Map ? error['message'] : null;
      if (message is String && message.isNotEmpty) {
        return 'Photo upload was rejected: $message';
      }
    } catch (_) {
      // Fall through to the generic message.
    }
    return 'Photo upload failed (code ${response.statusCode}).';
  }
}
