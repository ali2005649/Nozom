/// Converts logical Arabic letters to presentation forms so TTF-based PDFs
/// render correctly joined RTL glyphs.
class ArabicReshaper {
  static const _isolated = 0;
  static const _final = 1;
  static const _initial = 2;
  static const _medial = 3;

  static const _forms = <String, List<String>>{
    'ء': ['\uFE80', '\uFE80', '\uFE80', '\uFE80'],
    'آ': ['\uFE81', '\uFE82', '\uFE81', '\uFE82'],
    'أ': ['\uFE83', '\uFE84', '\uFE83', '\uFE84'],
    'ؤ': ['\uFE85', '\uFE86', '\uFE85', '\uFE86'],
    'إ': ['\uFE87', '\uFE88', '\uFE87', '\uFE88'],
    'ئ': ['\uFE89', '\uFE8A', '\uFE8B', '\uFE8C'],
    'ا': ['\uFE8D', '\uFE8E', '\uFE8D', '\uFE8E'],
    'ب': ['\uFE8F', '\uFE90', '\uFE91', '\uFE92'],
    'ة': ['\uFE93', '\uFE94', '\uFE93', '\uFE94'],
    'ت': ['\uFE95', '\uFE96', '\uFE97', '\uFE98'],
    'ث': ['\uFE99', '\uFE9A', '\uFE9B', '\uFE9C'],
    'ج': ['\uFE9D', '\uFE9E', '\uFE9F', '\uFEA0'],
    'ح': ['\uFEA1', '\uFEA2', '\uFEA3', '\uFEA4'],
    'خ': ['\uFEA5', '\uFEA6', '\uFEA7', '\uFEA8'],
    'د': ['\uFEA9', '\uFEAA', '\uFEA9', '\uFEAA'],
    'ذ': ['\uFEAB', '\uFEAC', '\uFEAB', '\uFEAC'],
    'ر': ['\uFEAD', '\uFEAE', '\uFEAD', '\uFEAE'],
    'ز': ['\uFEAF', '\uFEB0', '\uFEAF', '\uFEB0'],
    'س': ['\uFEB1', '\uFEB2', '\uFEB3', '\uFEB4'],
    'ش': ['\uFEB5', '\uFEB6', '\uFEB7', '\uFEB8'],
    'ص': ['\uFEB9', '\uFEBA', '\uFEBB', '\uFEBC'],
    'ض': ['\uFEBD', '\uFEBE', '\uFEBF', '\uFEC0'],
    'ط': ['\uFEC1', '\uFEC2', '\uFEC3', '\uFEC4'],
    'ظ': ['\uFEC5', '\uFEC6', '\uFEC7', '\uFEC8'],
    'ع': ['\uFEC9', '\uFECA', '\uFECB', '\uFECC'],
    'غ': ['\uFECD', '\uFECE', '\uFECF', '\uFED0'],
    'ف': ['\uFED1', '\uFED2', '\uFED3', '\uFED4'],
    'ق': ['\uFED5', '\uFED6', '\uFED7', '\uFED8'],
    'ك': ['\uFED9', '\uFEDA', '\uFEDB', '\uFEDC'],
    'ل': ['\uFEDD', '\uFEDE', '\uFEDF', '\uFEE0'],
    'م': ['\uFEE1', '\uFEE2', '\uFEE3', '\uFEE4'],
    'ن': ['\uFEE5', '\uFEE6', '\uFEE7', '\uFEE8'],
    'ه': ['\uFEE9', '\uFEEA', '\uFEEB', '\uFEEC'],
    'و': ['\uFEED', '\uFEEE', '\uFEED', '\uFEEE'],
    'ى': ['\uFEEF', '\uFEF0', '\uFEEF', '\uFEF0'],
    'ي': ['\uFEF1', '\uFEF2', '\uFEF3', '\uFEF4'],
    'لا': ['\uFEFB', '\uFEFC', '\uFEFB', '\uFEFC'],
    'لآ': ['\uFEF5', '\uFEF6', '\uFEF5', '\uFEF6'],
    'لأ': ['\uFEF7', '\uFEF8', '\uFEF7', '\uFEF8'],
    'لإ': ['\uFEF9', '\uFEFA', '\uFEF9', '\uFEFA'],
  };

  static const _nonConnectors = {
    'ء',
    'آ',
    'أ',
    'ؤ',
    'إ',
    'ا',
    'د',
    'ذ',
    'ر',
    'ز',
    'و',
    'ة',
    'ى',
    'لا',
    'لآ',
    'لأ',
    'لإ',
  };

  static String reshape(String input) {
    if (input.isEmpty) return input;
    final chars = _mergeLamAlef(input.split(''));
    final buffer = StringBuffer();

    for (var i = 0; i < chars.length; i++) {
      final current = chars[i];
      if (!_forms.containsKey(current)) {
        buffer.write(current);
        continue;
      }

      final prev = _previousArabic(chars, i);
      final next = _nextArabic(chars, i);
      final joinsPrev = prev != null && _connectsToNext(prev);
      final joinsNext = next != null && _connectsToNext(current);

      var form = _isolated;
      if (joinsPrev && joinsNext) {
        form = _medial;
      } else if (joinsPrev) {
        form = _final;
      } else if (joinsNext) {
        form = _initial;
      }

      buffer.write(_forms[current]![form]);
    }

    return buffer.toString();
  }

  static List<String> _mergeLamAlef(List<String> chars) {
    final merged = <String>[];
    for (var i = 0; i < chars.length; i++) {
      if (chars[i] == 'ل' && i + 1 < chars.length) {
        final next = chars[i + 1];
        if (next == 'ا') {
          merged.add('لا');
          i++;
          continue;
        }
        if (next == 'أ') {
          merged.add('لأ');
          i++;
          continue;
        }
        if (next == 'إ') {
          merged.add('لإ');
          i++;
          continue;
        }
        if (next == 'آ') {
          merged.add('لآ');
          i++;
          continue;
        }
      }
      merged.add(chars[i]);
    }
    return merged;
  }

  static bool _connectsToNext(String char) {
    return _forms.containsKey(char) && !_nonConnectors.contains(char);
  }

  static String? _previousArabic(List<String> chars, int index) {
    if (index <= 0) return null;
    final prev = chars[index - 1];
    return _forms.containsKey(prev) ? prev : null;
  }

  static String? _nextArabic(List<String> chars, int index) {
    if (index + 1 >= chars.length) return null;
    final next = chars[index + 1];
    return _forms.containsKey(next) ? next : null;
  }
}
