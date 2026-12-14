import 'dart:convert';
import 'dart:io';

/// Lightweight local DeepL API Free relay kept strictly on the administrator's
/// computer (Section 2.5 & 3.5: keeps `DEEPL_API_KEY` out of Firebase Hosting JS).
///
/// Usage:
///   $env:DEEPL_API_KEY = "your-deepl-free-key:fx"
///   dart run tool/deepl_relay.dart
Future<void> main() async {
  final envKey = (Platform.environment['DEEPL_API_KEY'] ?? '').trim();
  final port = int.tryParse(Platform.environment['PORT'] ?? '8787') ?? 8787;

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln(
    'BattleLingual DeepL Relay listening on http://127.0.0.1:$port '
    '(Key configured: ${envKey.isNotEmpty})',
  );

  await for (final req in server) {
    req.response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type, Authorization')
      ..set('Content-Type', 'application/json; charset=utf-8');

    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      continue;
    }

    if (req.method == 'GET' && req.uri.path == '/status') {
      req.response.write(jsonEncode({
        'ok': true,
        'configured': envKey.isNotEmpty,
        'tier': (envKey.isEmpty || envKey.endsWith(':fx')) ? 'free' : 'pro',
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

      // Accept DEEPL_API_KEY from env, or optional DeepL-Auth-Key header / localKey field.
      final authHeader = req.headers.value('authorization') ?? '';
      final headerKey = authHeader.startsWith('DeepL-Auth-Key ')
          ? authHeader.substring('DeepL-Auth-Key '.length).trim()
          : '';
      final bodyKey = ((body['localKey'] as String?) ?? '').trim();
      final activeKey = envKey.isNotEmpty
          ? envKey
          : (headerKey.isNotEmpty ? headerKey : bodyKey);

      if (activeKey.isEmpty) {
        req.response.statusCode = HttpStatus.serviceUnavailable;
        req.response.write(jsonEncode({
          'ok': false,
          'error': 'DEEPL_API_KEY is not set on this computer.',
        }));
        await req.response.close();
        continue;
      }

      // Support DeepLService's `{"text": [...], "source_lang", "target_lang"}`
      // as well as `{word, example, sourceLang, targetLang}`.
      final rawTexts = body['text'];
      final List<String> texts;
      if (rawTexts is List) {
        texts = rawTexts
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList();
      } else {
        final word = ((body['word'] as String?) ?? '').trim();
        final example = ((body['example'] as String?) ?? '').trim();
        texts = [
          if (word.isNotEmpty) word,
          if (example.isNotEmpty) example,
        ];
      }

      if (texts.isEmpty) {
        req.response.statusCode = HttpStatus.badRequest;
        req.response.write(jsonEncode({'ok': false, 'error': 'No text provided'}));
        await req.response.close();
        continue;
      }

      final sourceLang = ((body['source_lang'] ?? body['sourceLang'] ?? 'EN')
              .toString())
          .trim()
          .toUpperCase();
      final targetLang = ((body['target_lang'] ?? body['targetLang'] ?? 'ES')
              .toString())
          .trim()
          .toUpperCase();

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
      req.response.write(jsonEncode({
        'ok': true,
        'translations': translations,
        if (translations.isNotEmpty)
          'wordTranslation': translations[0]['text'] as String? ?? '',
        if (translations.length > 1)
          'exampleTranslation': translations[1]['text'] as String? ?? '',
      }));
      await req.response.close();
    } catch (e) {
      req.response.statusCode = HttpStatus.internalServerError;
      req.response.write(jsonEncode({'ok': false, 'error': '$e'}));
      await req.response.close();
    }
  }
}
