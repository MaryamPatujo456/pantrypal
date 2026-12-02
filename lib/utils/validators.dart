/// Reusable form validators. Each returns an error message or null if valid.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email';
    if (!_emailRegex.hasMatch(v)) return 'Please enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if ((value ?? '').isEmpty) return 'Please confirm your password';
      if (value != original()) return 'Passwords do not match';
      return null;
    };
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your name';
    if (v.length < 2) return 'Name is too short';
    if (v.length > 40) return 'Name is too long';
    return null;
  }

  static String? requiredField(String? value, {String field = 'This field'}) {
    if ((value?.trim() ?? '').isEmpty) return '$field is required';
    return null;
  }

  static String? positiveNumber(String? value, {String field = 'Value'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid number';
    if (n <= 0) return '$field must be greater than 0';
    if (n > 1000000) return '$field is too large';
    return null;
  }

  static String? nonNegativeNumber(String? value, {String field = 'Value'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid number';
    if (n < 0) return '$field cannot be negative';
    if (n > 10000000) return '$field is too large';
    return null;
  }
}
