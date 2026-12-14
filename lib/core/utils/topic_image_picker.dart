import 'topic_image_picker_stub.dart'
    if (dart.library.js_interop) 'topic_image_picker_web.dart' as impl;

/// Opens the browser image file picker on web, resizes the selected image
/// into a compact icon (max 128x128), and returns a `data:image/...;base64,...` URI.
/// Returns `null` if canceled or unsupported on non-web platforms.
Future<String?> pickTopicIconImage() => impl.pickTopicIconImageImpl();
