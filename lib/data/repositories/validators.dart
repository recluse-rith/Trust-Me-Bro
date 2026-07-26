class Validators {
  Validators._();

  static String? requiredText(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required.';
    return null;
  }

  static String? email(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required.';
    final RegExp pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!pattern.hasMatch(text)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    final String text = value ?? '';
    if (text.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Z]').hasMatch(text)) return 'Add an uppercase letter.';
    if (!RegExp(r'[a-z]').hasMatch(text)) return 'Add a lowercase letter.';
    if (!RegExp(r'[0-9]').hasMatch(text)) return 'Add a number.';
    return null;
  }
}
