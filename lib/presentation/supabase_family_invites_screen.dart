import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/theme.dart';
import '../domain/convites_validacao.dart';
import '../services/family_service.dart';
import '../services/family_invites_service.dart';
import 'common.dart';

/// Gerir convites e permissões de uma família real.
/// Este ecrã é apresentado apenas ao administrador no Flutter.
/// O Supabase volta a verificar a permissão em cada operação.
class SupabaseFamilyInvitesScreen extends StatefulWidget {
  const SupabaseFamilyInvitesScreen({super.key, required this.familia});

  final FamiliaRemota familia;

  @override
  State<SupabaseFamilyInvitesScreen> createState() =>
      _SupabaseFamilyInvitesScreenState();
}

class _SupabaseFamilyInvitesScreenState
    extends State<SupabaseFamilyInvitesScreen> {
  final _service = FamilyInvitesService();

  bool _aCarregar = true;
  bool _aGuardar = false;
  String? _erro;
  String? _codigoCriado;
  List<PermissaoFamiliar> _membros = [];
  List<ConviteFamiliar> _convites = [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final membros = await _service.listarPermissoes(widget.familia.id);
      final convites = await _service.listarConvites(widget.familia.id);
      if (!mounted) return;
      setState(() {
        _membros = membros;
        _convites = convites;
      });
    } on PostgrestException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar membros e convites.');
      }
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _criarConvite() async {
    final dados = await showDialog<_DadosConvite>(
      context: context,
      builder: (_) => const _NovoConviteDialog(),
    );
    if (dados == null || !mounted) return;
    setState(() => _aGuardar = true);
    try {
      final codigo = await _service.criarConvite(
        familiaId: widget.familia.id,
        email: dados.email,
        podeEditar: dados.podeEditar,
      );
      if (!mounted) return;
      // O código aparece num cartão persistente: não abre outro diálogo
      // durante a animação de fecho do formulário anterior.
      setState(() => _codigoCriado = codigo);
      await _carregar();
      _mensagem('Convite criado. Partilha o código com a pessoa convidada.');
    } on PostgrestException catch (erro) {
      _mensagem(erro.message);
    } on FormatException catch (erro) {
      _mensagem(erro.message);
    } catch (_) {
      _mensagem('Não foi possível criar o convite.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Future<void> _alterarPermissao(PermissaoFamiliar membro, bool valor) async {
    if (membro.administrador || !membro.ativo || _aGuardar) return;
    setState(() => _aGuardar = true);
    try {
      await _service.definirPermissao(
        familiaId: widget.familia.id,
        membroId: membro.id,
        podeEditar: valor,
      );
      await _carregar();
      _mensagem('Permissão atualizada.');
    } on PostgrestException catch (erro) {
      _mensagem(erro.message);
    } catch (_) {
      _mensagem('Não foi possível alterar a permissão.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  void _mensagem(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _copiar(String codigo) async {
    await Clipboard.setData(ClipboardData(text: codigo));
    _mensagem('Código copiado.');
  }

  String _data(DateTime data) {
    final local = data.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Membros e convites'),
          actions: [
            IconButton(
              tooltip: 'Atualizar',
              onPressed: _aCarregar ? null : _carregar,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: ContentList(children: [
            SectionHeading(
              'Gestão da família',
              subtitle: widget.familia.nome,
            ),
            const InfoBox(
              'Só o administrador pode convidar pessoas e alterar permissões. '
              'O código é válido durante 7 dias e só funciona com o email convidado.',
            ),
            if (_aCarregar)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_erro != null) ...[
              InfoBox(_erro!, icon: Icons.error_outline),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: _aGuardar ? null : _criarConvite,
                icon: const Icon(Icons.person_add_alt_outlined),
                label: Text(_aGuardar ? 'A guardar...' : 'Convidar familiar'),
              ),
              if (_codigoCriado != null) ...[
                const SizedBox(height: 16),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Código do convite criado',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        _codigoCriado!,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _copiar(_codigoCriado!),
                        icon: const Icon(Icons.copy),
                        label: const Text('Copiar código'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const SectionHeading('Membros e permissões'),
              if (_membros.isEmpty)
                const EmptyState('Sem membros', 'Ainda não há membros registados.'),
              for (final membro in _membros)
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(membro.nome,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(membro.email,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Row(children: [
                        StatusBadge(membro.administrador
                            ? 'Administrador'
                            : (membro.ativo ? 'Membro' : 'Inativo')),
                        const Spacer(),
                        if (membro.administrador)
                          const Text(
                            'Edição autorizada',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                      ]),
                      if (!membro.administrador && membro.ativo)
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pode editar o inventário'),
                          subtitle: const Text(
                            'Inclui consumo, desperdício e compras.',
                          ),
                          activeTrackColor: AppColors.primary,
                          value: membro.podeEditar,
                          onChanged: _aGuardar
                              ? null
                              : (valor) => _alterarPermissao(membro, valor),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              const SectionHeading('Convites enviados'),
              if (_convites.isEmpty)
                const EmptyState('Sem convites', 'Convida uma pessoa da família.'),
              for (final convite in _convites)
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(convite.email,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 5),
                      Text(
                        '${convite.estado} · Expira em ${_data(convite.expiraEm)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 9),
                      Row(children: [
                        StatusBadge(convite.podeEditar ? 'Edição' : 'Consulta'),
                        const Spacer(),
                        if (convite.pendente)
                          TextButton.icon(
                            onPressed: () => _copiar(convite.codigo),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Copiar código'),
                          ),
                      ]),
                    ],
                  ),
                ),
            ],
          ]),
        ),
      );
}

class _DadosConvite {
  const _DadosConvite(this.email, this.podeEditar);
  final String email;
  final bool podeEditar;
}

/// Diálogo que gere o seu próprio estado até a rota terminar a saída.
class _NovoConviteDialog extends StatefulWidget {
  const _NovoConviteDialog();

  @override
  State<_NovoConviteDialog> createState() => _NovoConviteDialogState();
}

class _NovoConviteDialogState extends State<_NovoConviteDialog> {
  String _email = '';
  bool _podeEditar = false;
  String? _erro;

  void _confirmar() {
    try {
      final email = ConvitesValidacao.email(_email);
      Navigator.of(context).pop(_DadosConvite(email, _podeEditar));
    } on FormatException catch (erro) {
      setState(() => _erro = erro.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Convidar familiar'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email da pessoa convidada',
                errorText: _erro,
              ),
              onChanged: (valor) => _email = valor,
              onSubmitted: (_) => _confirmar(),
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _podeEditar,
              title: const Text('Permitir edição'),
              subtitle: const Text('Pode alterar alimentos e compras.'),
              onChanged: (valor) => setState(() => _podeEditar = valor),
            ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(onPressed: _confirmar, child: const Text('Criar convite')),
        ],
      );
}
