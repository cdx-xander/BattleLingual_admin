import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

Future<String?> pickTopicIconImageImpl() async {
  final completer = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/png,image/jpeg,image/webp,image/gif,image/*';

  void finish(String? value) {
    if (!completer.isCompleted) completer.complete(value);
  }

  input.addEventListener(
    'cancel',
    ((web.Event _) => finish(null)).toJS,
  );

  input.addEventListener(
    'change',
    ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        finish(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        finish(null);
        return;
      }

      final reader = web.FileReader();
      reader.addEventListener(
        'error',
        ((web.Event _) => finish(null)).toJS,
      );
      reader.addEventListener(
        'load',
        ((web.Event _) {
          final rawResult = reader.result;
          if (rawResult == null || !rawResult.isA<JSString>()) {
            finish(null);
            return;
          }
          final dataUrl = (rawResult as JSString).toDart;
          final img = web.HTMLImageElement();
          img.addEventListener(
            'error',
            ((web.Event _) => finish(null)).toJS,
          );
          img.addEventListener(
            'load',
            ((web.Event _) {
              const maxSide = 128;
              final w = img.naturalWidth;
              final h = img.naturalHeight;
              if (w <= 0 || h <= 0) {
                finish(null);
                return;
              }
              final scale = math.min(1.0, maxSide / math.max(w, h));
              final targetW = math.max(1, (w * scale).round());
              final targetH = math.max(1, (h * scale).round());

              final canvas = web.HTMLCanvasElement()
                ..width = targetW
                ..height = targetH;
              final ctx = canvas.context2D;
              ctx.drawImage(img, 0, 0, targetW.toDouble(), targetH.toDouble());

              var encoded = canvas.toDataURL('image/png');
              if (encoded.length > 180000) {
                encoded = canvas.toDataURL('image/jpeg', 0.85.toJS);
              }
              finish(encoded);
            }).toJS,
          );
          img.src = dataUrl;
        }).toJS,
      );
      reader.readAsDataURL(file);
    }).toJS,
  );

  input.click();
  return completer.future;
}
