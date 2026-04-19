class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'L\'email est obligatoire.';
    }
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Format d\'email invalide.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est obligatoire.';
    }
    if (value.length < 6) {
      return 'Minimum 6 caractères.';
    }
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le nom est obligatoire.';
    }
    if (value.trim().length < 2) {
      return 'Minimum 2 caractères.';
    }
    return null;
  }

  static String? sessionCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Entre le code de session.';
    }
    if (value.trim().length != 6) {
      return 'Le code fait 6 chiffres.';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'Le code ne contient que des chiffres.';
    }
    return null;
  }

  static String? questionText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La question est obligatoire.';
    }
    if (value.trim().length < 5) {
      return 'Question trop courte.';
    }
    return null;
  }

  static String? required(String? value, {String label = 'Ce champ'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label est obligatoire.';
    }
    return null;
  }
}