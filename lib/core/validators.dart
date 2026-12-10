/// Form validators shared by every screen. Each returns `null` when the value
/// is valid, or an error message to show under the field.
///
/// The limits here match the limits enforced by `firestore.rules`, so the app
/// and the database agree on what a valid record looks like.
class Validators {
  Validators._();

  static const int nameMax = 100;
  static const int titleMin = 5;
  static const int titleMax = 100;
  static const int locationMax = 120;
  static const int descriptionMin = 15;
  static const int descriptionMax = 2000;
  static const int noteMax = 500;
  static const int passwordMin = 8;

  /// Students can only self-register with this domain; see [aluStudentEmail].
  static const String aluDomain = 'alustudent.com';

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? fullName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your full name';
    if (text.length < 2) return 'Name is too short';
    if (text.length > nameMax) return 'Name must be $nameMax characters or fewer';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address';
    if (!_emailPattern.hasMatch(text)) return 'Enter a valid email address';
    return null;
  }

  /// Used only on the registration form: self-service accounts must use the
  /// university's student email domain, so the app cannot be used by anyone
  /// outside ALU.
  static String? aluStudentEmail(String? value) {
    final text = value?.trim().toLowerCase() ?? '';
    if (text.isEmpty) return 'Enter your email address';
    if (!_emailPattern.hasMatch(text)) return 'Enter a valid email address';
    if (!text.endsWith('@$aluDomain')) {
      return 'Use your ALU student email (@$aluDomain)';
    }
    return null;
  }

  /// Used on the login form: we only check that something was typed, because
  /// older accounts may have been created with a shorter password.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  /// Used on registration: enforces a stronger password than Firebase's
  /// 6-character minimum.
  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Create a password';
    if (text.length < passwordMin) {
      return 'Use at least $passwordMin characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(text) || !RegExp(r'\d').hasMatch(text)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) return 'Confirm your password';
      if (value != original()) return 'Passwords do not match';
      return null;
    };
  }

  static String? incidentTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Give the incident a short title';
    if (text.length < titleMin) return 'Title must be at least $titleMin characters';
    if (text.length > titleMax) return 'Title must be $titleMax characters or fewer';
    return null;
  }

  static String? location(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Tell staff where it happened (e.g. Library, 2nd floor)';
    if (text.length > locationMax) {
      return 'Location must be $locationMax characters or fewer';
    }
    return null;
  }

  static String? description(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Describe what happened';
    if (text.length < descriptionMin) {
      return 'Please add more detail (at least $descriptionMin characters)';
    }
    if (text.length > descriptionMax) {
      return 'Description must be $descriptionMax characters or fewer';
    }
    return null;
  }

  static String? staffNote(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > noteMax) return 'Note must be $noteMax characters or fewer';
    return null;
  }
}
