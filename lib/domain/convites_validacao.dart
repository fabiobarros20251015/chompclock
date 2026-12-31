/// Valida o conteúdo introduzido antes de enviar pedidos ao Supabase.
/// A autorização e a verificação do email são sempre feitas no servidor.
abstract final class ConvitesValidacao {
  static String email(String valor) {
    final limpo = valor.trim().toLowerCase();
    final formato = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (limpo.length > 190 || !formato.hasMatch(limpo)) {
      throw const FormatException('Introduz um email válido.');
    }
    return limpo;
  }

  static String codigo(String valor) {
    final limpo = valor.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^[0-9A-F]{16}$').hasMatch(limpo)) {
      throw const FormatException('O código deve ter 16 caracteres.');
    }
    return limpo;
  }
}
