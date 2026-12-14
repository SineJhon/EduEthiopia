const _studentPasswordSpecialCharacters = "!@#\$%^&*()_+-=[]{};:'\"\\|<>?,./`~";

bool hasStudentPasswordSpecialCharacter(String password) {
  return password.split('').any(_studentPasswordSpecialCharacters.contains);
}

bool meetsStudentPasswordPolicy(String password) {
  return password.length >= 8 &&
      password.length <= 128 &&
      RegExp(r'\d').hasMatch(password) &&
      hasStudentPasswordSpecialCharacter(password);
}
