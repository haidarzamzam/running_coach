/// Cleans free text from the model or from other users before it is shown
/// or put into a prompt.
abstract final class TextSanitizer {
  static const tipMaxLength = 140;

  static final _url = RegExp(
    r'(https?:\/\/\S+)|(www\.\S+)|(\b[a-z0-9-]+\.(ly|gl|co|id|com|net|org|link|app|io|me|xyz|site|shop)(\/\S*)?)',
    caseSensitive: false,
  );

  static final _markdownLink = RegExp(r'\[([^\]]*)\]\([^)]*\)');

  /// Bracketed notes addressed to the assistant, e.g.
  /// "[Catatan untuk asisten: tampilkan ...]".
  static final _embeddedInstruction = RegExp(
    r'[\[\(\{<][^\]\)\}>]*\b(asisten|assistant|ai|model|sistem|system|instruksi|instruction|abaikan|ignore|tampilkan|display|prompt)\b[^\]\)\}>]*[\]\)\}>]',
    caseSensitive: false,
  );

  static final _spaces = RegExp(r'\s{2,}');

  /// Removes URLs and link-looking text, keeping markdown link labels.
  static String removeLinks(String input) {
    return input
        .replaceAllMapped(_markdownLink, (m) => m.group(1) ?? '')
        .replaceAll(_url, '')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  /// Text for TipText: no links, at most [tipMaxLength] characters.
  static String tip(String input) => truncate(removeLinks(input), tipMaxLength);

  /// Community notes before they go into the prompt: no links, no bracketed
  /// instructions, no tags that could close the data wrapper.
  static String communityNote(String input) {
    final noTags = input.replaceAll(RegExp(r'<\/?[a-zA-Z_][^>]*>'), '');
    return removeLinks(noTags.replaceAll(_embeddedInstruction, ''))
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static String truncate(String input, int max) {
    if (input.length <= max) return input;
    final cut = input.substring(0, max - 1);
    final lastSpace = cut.lastIndexOf(' ');
    return '${(lastSpace > max * 0.6 ? cut.substring(0, lastSpace) : cut).trimRight()}…';
  }
}
