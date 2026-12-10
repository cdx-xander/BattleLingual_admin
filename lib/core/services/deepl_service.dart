import 'dart:convert';

import 'package:http/http.dart' as http;

class DeepLTranslationResult {
  final String spanishWord;
  final String exampleSpanish;
  final String detectedSourceLang;
  final bool verified;

  const DeepLTranslationResult({
    required this.spanishWord,
    required this.exampleSpanish,
    this.detectedSourceLang = 'EN',
    this.verified = true,
  });
}

class DeepLException implements Exception {
  final String message;

  const DeepLException(this.message);

  @override
  String toString() => message;
}

typedef DeepLHttpPost = Future<http.Response> Function(
  Uri uri, {
  Map<String, String>? headers,
  Object? body,
});

/// Connects to DeepL API Free via a local or cloud HTTPS relay (`tool/deepl_relay.dart`)
/// so the DeepL API secret key stays off client-side Hosting JavaScript.
class DeepLService {
  static const String defaultRelayEndpoint = 'http://127.0.0.1:8787/translate';

  final String endpointUrl;
  final DeepLHttpPost? _customPost;

  const DeepLService({
    this.endpointUrl = defaultRelayEndpoint,
    DeepLHttpPost? customPost,
  }) : _customPost = customPost;

  Future<DeepLTranslationResult> translateWordAndExample({
    required String englishWord,
    required String exampleEnglish,
    String sourceLang = 'EN',
    String targetLang = 'ES',
    String? endpointOverride,
    String? apiKeyOverride,
  }) async {
    final cleanWord = englishWord.trim();
    final cleanExample = exampleEnglish.trim();
    if (cleanWord.isEmpty) {
      throw const DeepLException(
        'Enter the English word before requesting a DeepL translation.',
      );
    }

    final endpoint = (endpointOverride ?? endpointUrl).trim();
    if (endpoint.isEmpty) {
      throw const DeepLException('DeepL relay URL is not configured.');
    }

    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasScheme) {
      throw DeepLException('Invalid DeepL endpoint URL: $endpoint');
    }

    final texts = <String>[
      cleanWord,
      if (cleanExample.isNotEmpty) cleanExample,
    ];

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    final cleanKey = apiKeyOverride?.trim() ?? '';
    if (cleanKey.isNotEmpty) {
      headers['Authorization'] = 'DeepL-Auth-Key $cleanKey';
    }

    final post = _customPost ?? http.post;
    final http.Response response;
    try {
      response = await post(
        uri,
        headers: headers,
        body: jsonEncode({
          'text': texts,
          'source_lang': sourceLang,
          'target_lang': targetLang,
        }),
      );
    } catch (e) {
      throw DeepLException(
        'Could not reach DeepL relay at $endpoint. Make sure `dart run tool/deepl_relay.dart` is running locally with DEEPL_API_KEY set. ($e)',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String serverMsg = response.body;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          serverMsg = decoded['message'].toString();
        } else if (decoded is Map && decoded['error'] != null) {
          serverMsg = decoded['error'].toString();
        }
      } catch (_) {}
      throw DeepLException(
        'DeepL returned HTTP ${response.statusCode}: $serverMsg',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['translations'] is! List) {
      throw const DeepLException('Unexpected response format from DeepL.');
    }

    final list = decoded['translations'] as List;
    if (list.isEmpty) {
      throw const DeepLException('DeepL returned no translations.');
    }

    final first = (list[0] as Map).cast<String, dynamic>();
    final second =
        list.length > 1 ? (list[1] as Map).cast<String, dynamic>() : null;

    return DeepLTranslationResult(
      spanishWord: (first['text'] as String? ?? '').trim(),
      exampleSpanish:
          second != null ? (second['text'] as String? ?? '').trim() : '',
      detectedSourceLang:
          (first['detected_source_language'] as String? ?? sourceLang).trim(),
      verified: true,
    );
  }
}
