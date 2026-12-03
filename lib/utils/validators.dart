import 'constants.dart';

class Validators {
  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static bool isValidEmail(String value) => _emailRegex.hasMatch(value.trim());

  static bool isValidPassword(String value) =>
      value.length >= AppLimits.minPasswordLength;

  /// Used as a TextFormField validator: returns an error message or null.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    if (!isValidEmail(value)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (!isValidPassword(value)) {
      return 'Password must be at least ${AppLimits.minPasswordLength} characters';
    }
    return null;
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Full name is required';
    if (name.length < 3) return 'Name must be at least 3 characters';
    if (!RegExp(r"^[A-Za-z][A-Za-z .'-]*$").hasMatch(name)) {
      return 'Use letters only';
    }
    return null;
  }

  /// "0300 1234567" / "300 1234567" -> "3001234567"
  static String normalizePhone(String value) {
    var digits = value.replaceAll(' ', '');
    if (digits.startsWith('0')) digits = digits.substring(1);
    return digits;
  }

  static bool isValidPhone(String value) =>
      RegExp(r'^3\d{9}$').hasMatch(normalizePhone(value));

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Mobile number is required';
    if (!isValidPhone(value)) return 'Enter a valid number, e.g. 300 1234567';
    return null;
  }

  /// 0 = empty, 1 = weak, 2 = medium, 3 = strong.
  static int passwordStrength(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Za-z]').hasMatch(value) && RegExp(r'\d').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return score == 0 ? 1 : score;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? requiredText(String? value, String label, {int min = 1}) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return '$label is required';
    if (t.length < min) return '$label must be at least $min characters';
    return null;
  }

  static String? price(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return 'Price is required';
    final n = int.tryParse(t);
    if (n == null || n <= 0) return 'Enter a valid price';
    return null;
  }

  /// Optional. When filled it must be a valid number lower than the regular price.
  static String? promoPrice(String? value, String regularPrice) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    final regular = int.tryParse(regularPrice.trim());
    if (n == null || n <= 0) return 'Enter a valid price';
    if (regular != null && n >= regular) return 'Must be lower than the price';
    return null;
  }

  /// Optional "15" or "15-20".
  static String? prepTime(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return null;
    if (!RegExp(r'^\d{1,3}(-\d{1,3})?$').hasMatch(t)) return 'Use e.g. 15 or 15-20';
    return null;
  }

  /// Optional latitude/longitude validator within [min, max].
  static String? coordinate(
    String? value, {
    required double min,
    required double max,
    required String label,
  }) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return null;
    final n = double.tryParse(t);
    if (n == null || n < min || n > max) {
      return 'Enter a valid $label ($min to $max)';
    }
    return null;
  }
}