import 'dart:convert';
import 'dart:io';

/// Lightweight local DeepL API Free relay kept strictly on the administrator's
/// computer (Section 2.5 & 3.5: keeps `DEEPL_API_KEY` out of Firebase Hosting JS).
///
/// Usage:
///   set DEEPL_API_KEY=your-deepl-free-key:fx
///   dart run tool/deepl_relay.dart
Future<void> main() async {
  final apiKey = (Platform.environment['DEEPL_API_KEY'] ?? '').trim();
  final port = int.tryParse(Platform.environment['PORT'] ?? '8787') ?? 8787;

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln(
    'BattleLingual DeepL Relay listening on http://127.0.0.1:$port '
    '(Key configured: ${apiKey.isNotEmpty})',
  );

  await for (final req in server) {
    req.response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type')
      ..set('Content-Type', 'application/json; charset=utf-8');

    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      continue;
    }

    if (req.method == 'GET' && req.uri.path == '/status') {
      req.response.write(jsonEncode({
        'ok': true,
        'configured': apiKey.isNotEmpty,
        'tier': (apiKey.isEmpty || apiKey.endsWith(':fx')) ? 'free' : 'pro',
      }));
      await req.response.close();
      continue;
    }

    if (req.method != 'POST' || req.uri.path != '/translate') {
      req.response.statusCode = HttpStatus.notFound;
      req.response.write(jsonEncode({'ok': false, 'error': 'Unknown route'}));
      await req.response.close();
      continue;
    }

    try {
      final raw = await utf8.decoder.bind(req).join();
      final body = jsonDecode(raw) as Map<String, dynamic>;
      final activeKey =
          apiKey.isNotEmpty ? apiKey : ((body['localKey'] as String?) ?? '').trim();

      if (activeKey.isEmpty) {
        req.response.statusCode = HttpStatus.serviceUnavailable;
        req.response.write(jsonEncode({
          'ok': false,
          'error': 'DEEPL_API_KEY is not set on this computer.',
        }));
        await req.response.close();
        continue;
      }

      final word = ((body['word'] as String?) ?? '').trim();
      final example = ((body['example'] as String?) ?? '').trim();
      final sourceLang =
          ((body['sourceLang'] as String?) ?? 'EN').trim().toUpperCase();
      final targetLang =
          ((body['targetLang'] as String?) ?? 'ES').trim().toUpperCase();

      final texts = <String>[
        if (word.isNotEmpty) word,
        if (example.isNotEmpty) example,
      ];
      if (texts.isEmpty) {
        req.response.statusCode = HttpStatus.badRequest;
        req.response.write(jsonEncode({'ok': false, 'error': 'No text provided'}));
        await req.response.close();
        continue;
      }

      final endpoint = Uri.parse(
        activeKey.endsWith(':fx')
            ? 'https://api-free.deepl.com/v2/translate'
            : 'https://api.deepl.com/v2/translate',
      );

      final client = HttpClient();
      final outReq = await client.postUrl(endpoint);
      outReq.headers.set('Authorization', 'DeepL-Auth-Key $activeKey');
      outReq.headers.contentType = ContentType.json;
      outReq.write(jsonEncode({
        'text': texts,
        'source_lang': sourceLang,
        'target_lang': targetLang,
      }));
      final outRes = await outReq.close();
      final outBody = await utf8.decoder.bind(outRes).join();
      client.close();

      if (outRes.statusCode < 200 || outRes.statusCode >= 300) {
        req.response.statusCode = outRes.statusCode;
        req.response.write(jsonEncode({
          'ok': false,
          'error': 'DeepL error (${outRes.statusCode}): $outBody',
        }));
        await req.response.close();
        continue;
      }

      final decoded = jsonDecode(outBody) as Map<String, dynamic>;
      final translations = (decoded['translations'] as List).cast<Map>();
      int idx = 0;
      final translatedWord =
          word.isNotEmpty ? (translations[idx++]['text'] as String? ?? '') : '';
      final translatedExample =
          example.isNotEmpty ? (translations[idx++]['text'] as String? ?? '') : '';

      req.response.write(jsonEncode({
        'ok': true,
        'wordTranslation': translatedWord,
        'exampleTranslation': translatedExample,
      }));
      await req.response.close();
    } catch (e) {
      req.response.statusCode = HttpStatus.internalServerError;
      req.response.write(jsonEncode({'ok': false, 'error': '$e'}));
      await req.response.close();
    }
  }
}
