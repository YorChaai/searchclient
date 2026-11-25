import 'dart:typed_data';
import 'file_saver_io.dart'
    if (dart.library.js_interop) 'file_saver_web.dart' as impl;

Future<String> saveAndShareExcel(Uint8List bytes, String fileName) {
  return impl.saveAndShareExcelImpl(bytes, fileName);
}
