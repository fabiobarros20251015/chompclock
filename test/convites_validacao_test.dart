import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/convites_validacao.dart';
import 'package:chompclock/services/family_invites_service.dart';

void main() {
  group('Convites: validação', () {
    test('normaliza emails', () {
      expect(ConvitesValidacao.email('  DIANA@Exemplo.pt '), 'diana@exemplo.pt');
    });
    test('rejeita emails inválidos e longos', () {
      for (final entrada in ['', 'teste', 'nome@', 'nome teste@site.pt']) {
        expect(() => ConvitesValidacao.email(entrada), throwsFormatException);
      }
      expect(() => ConvitesValidacao.email("${List.filled(180, 'a').join()}@exemplo.pt"),
          throwsFormatException);
    });
    test('aceita código em minúsculas e com separadores', () {
      expect(ConvitesValidacao.codigo(' abcd-1234 ef56 7890 '),
          'ABCD1234EF567890');
    });
    test('rejeita código com tamanho ou caracteres inválidos', () {
      for (final entrada in ['', 'TESTE', 'ABCD1234EF56789G']) {
        expect(() => ConvitesValidacao.codigo(entrada), throwsFormatException);
      }
    });
  });
  test('interpreta um convite e o estado pendente', () {
    final convite = ConviteFamiliar.fromJson({
      'id_convite': 8,
      'email_destino': 'diana@exemplo.pt',
      'codigo': 'ABCD1234EF567890',
      'estado': 'pendente',
      'expira_em': '2027-01-15T12:30:00+00:00',
      'pode_editar_inventario': true,
    });
    expect(convite.pendente, isTrue);
    expect(convite.podeEditar, isTrue);
  });
  test('não considera um administrador editável via o controlo de membro', () {
    final admin = PermissaoFamiliar.fromJson({
      'id_membro': 3,
      'nome': 'Fábio',
      'email': 'fabio@exemplo.pt',
      'papel': 'administrador',
      'estado': 'ativo',
      'pode_editar_inventario': true,
    });
    expect(admin.administrador, isTrue);
    expect(admin.ativo, isTrue);
  });
}
