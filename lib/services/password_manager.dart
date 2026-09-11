import 'package:crypto/crypto.dart';
import 'dart:convert';

class PasswordManager {
  static String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  static bool verifyPassword(String password, String hash) {
    return hashPassword(password) == hash;
  }

  static bool isPasswordStrong(String password) {
    if (password.length < 6) return false;
    bool hasLowercase = password.contains(RegExp(r'[a-z]'));
    bool hasDigit = password.contains(RegExp(r'[0-9]'));
    
    return hasLowercase && hasDigit;
  }

  static String getPasswordStrengthMessage(String password) {
    if (password.isEmpty) return 'Password is empty';
    if (password.length < 6) return 'Minimum 6 characters required';
    
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) score++;

    switch (score) {
      case 0:
      case 1:
        return 'Weak - Add uppercase, numbers, and special characters';
      case 2:
        return 'Fair - Add more character variety';
      case 3:
      case 4:
        return 'Good - Well balanced password';
      case 5:
        return 'Strong - Excellent password';
      default:
        return 'Password strength unknown';
    }
  }
}
