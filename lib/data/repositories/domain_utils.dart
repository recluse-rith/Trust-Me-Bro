class DomainUtils {
  DomainUtils._();

  static String normalize(String input) {
    String text = input.trim().toLowerCase();
    if (text.isEmpty) return '';
    if (!text.startsWith('http://') && !text.startsWith('https://')) {
      text = 'https://$text';
    }
    final Uri? uri = Uri.tryParse(text);
    if (uri == null) return '';
    String host = uri.host;
    if (host.startsWith('www.')) host = host.substring(4);
    return host;
  }

  static bool isValid(String input) {
    final String domain = normalize(input);
    return RegExp(r'^(?=.{1,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$')
        .hasMatch(domain);
  }
}
