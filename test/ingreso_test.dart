import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:domi/comun/ingreso.dart';

void main() {
  test('errores de autenticación en español', () {
    expect(errorEnEspanol(const AuthException(
        'For security purposes, you can only request this after 39 seconds.')),
        startsWith('Espera 39 segundos'));
    expect(errorEnEspanol(const AuthException('Invalid login credentials', code: 'invalid_credentials')),
        'Correo o contraseña incorrectos.');
    expect(errorEnEspanol(const AuthException('Email not confirmed')), contains('confirmar'));
  });
}
