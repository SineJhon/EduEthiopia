const _studentPasswordSpecialCharacters = "!@#\$%^&*()_+-=[]{};:'\"\\|<>?,./`~";

bool hasStudentPasswordMinLength(String password) =>
    password.length >= 8 && password.length <= 128;

bool hasStudentPasswordLetter(String password) =>
    RegExp(r'[A-Za-z]').hasMatch(password);

bool hasStudentPasswordNumber(String password) =>
    RegExp(r'\d').hasMatch(password);

bool hasStudentPasswordSpecialCharacter(String password) =>
    password.split('').any(_studentPasswordSpecialCharacters.contains);

bool meetsStudentPasswordPolicy(String password) {
  return hasStudentPasswordMinLength(password) &&
      hasStudentPasswordLetter(password) &&
      hasStudentPasswordNumber(password) &&
      hasStudentPasswordSpecialCharacter(password);
}
