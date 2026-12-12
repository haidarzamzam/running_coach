import 'dart:convert';

/// Helpers for model output that mixes prose with A2UI JSON.
///
/// Small models sometimes write a sentence in the middle of a JSON block.
/// genui then cannot parse the block and passes the whole thing on as text,
/// so the program never renders and raw JSON lands in the coach note.
abstract final class A2uiText {
  static final _fence = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```');
  static final _number = RegExp(r'^-?\d+(\.\d+)?,?$');
  static final _quoted = RegExp(r'^"(?:[^"\\]|\\.)*"\s*(:.*|,)?$');

  /// True for a line that is JSON syntax rather than prose.
  static bool looksLikeJson(String line) {
    final t = line.trim();
    if (t.isEmpty) return false;
    if ('{}[],'.contains(t[0])) return true;
    if (_quoted.hasMatch(t)) return true;
    if (_number.hasMatch(t)) return true;
    return const {
      'true',
      'false',
      'null',
      'true,',
      'false,',
      'null,',
    }.contains(t);
  }

  /// Fenced JSON blocks that do not parse as written, repaired by dropping
  /// the prose lines inside them. Blocks that already parse are skipped
  /// (genui handled them) and blocks that stay broken are left out.
  static List<String> repairBrokenBlocks(String text) {
    final out = <String>[];
    for (final m in _fence.allMatches(text)) {
      final body = m.group(1)!;
      if (_parses(body)) continue;
      final kept = body.split('\n').where(looksLikeJson).join('\n');
      if (kept.isNotEmpty && _parses(kept)) out.add(kept);
    }
    return out;
  }

  /// The prose of a reply without code fences or JSON lines.
  static String proseOnly(String text) {
    final lines = text
        .split('\n')
        .where((l) => !l.trim().startsWith('```') && !looksLikeJson(l))
        .map((l) => l.trimRight());
    return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static bool _parses(String s) {
    try {
      jsonDecode(s);
      return true;
    } on FormatException {
      return false;
    }
  }
}
