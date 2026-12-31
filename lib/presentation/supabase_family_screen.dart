import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/theme.dart';
import '../services/family_service.dart';
import '../services/family_invites_service.dart';
import '../domain/convites_validacao.dart';
import 'common.dart';
import 'supabase_alertas_screen.dart';
import 'supabase_dashboard_screen.dart';
import 'supabase_estatisticas_screen.dart';
import 'supabase_family_invites_screen.dart';
import 'supabase_inventory_screen.dart';
import 'supabase_shopping_screen.dart';

/// Lista de famílias associadas à conta autenticada.
class SupabaseFamilyScreen extends StatefulWidget {
  const SupabaseFamilyScreen({super.key});

  @override
  State<SupabaseFamilyScreen> createState() => _SupabaseFamilyScreenState();
}

class _SupabaseFamilyScreenState extends State<SupabaseFamilyScreen> {
  final _families = FamilyService();
  final _name = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  List<FamiliaRemota> _familias = [];
  List<MembroRemoto> _membros = [];
  FamiliaRemota? _selecionada;
  bool _aCarregar = true;
  bool _aCarregarMembros = false;
  bool _aCriar = false;
  bool _aAderir = false;
  bool _mostrarFormulario = false;
  String? _erro;
  String? _erroMembros;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _carregar({int? selecionarId}) async {
    if (!mounted) return;
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      // Associa contas anteriores ao trigger ao respetivo perfil do DER.
      await _families.garantirPerfil();
      final result = await _families.listarFamilias();
      if (!mounted) return;
      final atualId = selecionarId ?? _selecionada?.id;
      FamiliaRemota? escolhida;
      for (final familia in result) {
        if (familia.id == atualId) {
          escolhida = familia;
          break;
        }
      }
      escolhida ??= result.isNotEmpty ? result.first : null;
      setState(() {
        _familias = result;
        _selecionada = escolhida;
        _membros = [];
        _aCarregar = false;
        _mostrarFormulario = result.isEmpty;
      });
      if (escolhida != null) await _carregarMembros(escolhida.id);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _aCarregar = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as famílias. Verifica a ligação e tenta novamente.';
        _aCarregar = false;
      });
    }
  }

  Future<void> _carregarMembros(int idFamilia) async {
    if (!mounted) return;
    setState(() {
      _aCarregarMembros = true;
      _erroMembros = null;
    });
    try {
      final result = await _families.listarMembros(idFamilia);
      if (!mounted || _selecionada?.id != idFamilia) return;
      setState(() => _membros = result);
    } on PostgrestException catch (e) {
      if (!mounted || _selecionada?.id != idFamilia) return;
      setState(() => _erroMembros = e.message);
    } catch (_) {
      if (!mounted || _selecionada?.id != idFamilia) return;
      setState(() => _erroMembros = 'Não foi possível consultar os membros.');
    } finally {
      if (mounted && _selecionada?.id == idFamilia) {
        setState(() => _aCarregarMembros = false);
      }
    }
  }

  Future<void> _criarFamilia() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _aCriar = true);
    try {
      final novaId = await _families.criarFamilia(_name.text);
      if (!mounted) return;
      _name.clear();
      await _carregar(selecionarId: novaId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Família criada com sucesso.'),
      ));
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível criar a família. Tenta novamente.'),
      ));
    } finally {
      if (mounted) setState(() => _aCriar = false);
    }
  }

  void _selecionar(FamiliaRemota familia) {
    if (_selecionada?.id == familia.id) return;
    setState(() {
      _selecionada = familia;
      _membros = [];
    });
    _carregarMembros(familia.id);
  }

  /// Abre o painel com os dados reais da família selecionada.
  /// Ao voltar, recarrega a lista para refletir eventuais alterações.
  Future<void> _abrirPainel(FamiliaRemota familia) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SupabaseDashboardScreen(
          idFamilia: familia.id,
          nomeFamilia: familia.nome,
          abrirInventario: (_) => SupabaseInventoryScreen(familia: familia),
          abrirAlertas: (_) => SupabaseAlertasScreen(familiaId: familia.id),
          abrirCompras: (_) => SupabaseShoppingScreen(familia: familia),
        ),
      ),
    );
    if (!mounted) return;
    await _carregar(selecionarId: familia.id);
  }

  Future<void> _aderirComCodigo() async {
    final codigo = await showDialog<String>(
      context: context,
      builder: (_) => const _AderirComCodigoDialog(),
    );
    if (codigo == null || !mounted) return;
    setState(() => _aAderir = true);
    try {
      await _families.garantirPerfil();
      final idFamilia = await FamilyInvitesService().aceitarConvite(codigo);
      if (!mounted) return;
      await _carregar(selecionarId: idFamilia);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Convite aceite. Já podes consultar a família.'),
      ));
    } on PostgrestException catch (erro) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)),
      );
    } on FormatException catch (erro) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível aceitar o convite.')),
      );
    } finally {
      if (mounted) setState(() => _aAderir = false);
    }
  }

  Future<void> _gerirConvites(FamiliaRemota familia) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SupabaseFamilyInvitesScreen(familia: familia),
      ),
    );
    if (mounted) await _carregar(selecionarId: familia.id);
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final nome = user?.userMetadata?['nome']?.toString();
    final saudacao = nome != null && nome.trim().isNotEmpty ? nome : user?.email ?? 'Utilizador';
    final atual = _selecionada;

    return Scaffold(
      appBar: AppBar(title: const Text('ChompClock'), actions: [
        IconButton(
          tooltip: 'Atualizar famílias',
          onPressed: _aCarregar || _aCriar ? null : () => _carregar(),
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'Terminar sessão',
          onPressed: () async => Supabase.instance.client.auth.signOut(),
          icon: const Icon(Icons.logout),
        ),
      ]),
      body: SafeArea(
        child: ContentList(children: [
          SectionHeading('As tuas famílias', subtitle: 'Sessão iniciada como $saudacao'),
          if (_aCarregar) ...[
            const SizedBox(height: 40),
            const Center(child: CircularProgressIndicator()),
          ] else if (_erro != null) ...[
            InfoBox(_erro!, icon: Icons.error_outline),
            FilledButton(onPressed: () => _carregar(), child: const Text('Tentar novamente')),
          ] else ...[
            if (_familias.isEmpty)
              const InfoBox('Ainda não tens nenhuma família. Cria uma para começar a organizar os alimentos.'),
            for (final familia in _familias)
              SurfaceCard(onTap: () => _selecionar(familia), child: Row(children: [
                Icon(
                  _selecionada?.id == familia.id ? Icons.check_circle : Icons.home_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(familia.nome, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 5),
                  Text('${familia.totalMembros} membro(s) · ${familia.papel}',
                    style: Theme.of(context).textTheme.bodySmall),
                ])),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ])),
            if (atual != null) ...[
              const SizedBox(height: 14),
              SectionHeading('Família selecionada', subtitle: atual.nome),
              InfoBox(atual.papel == 'administrador'
                  ? 'És administrador desta família e tens permissão para gerir os alimentos.'
                  : atual.podeEditarInventario
                      ? 'Tens permissão para editar o inventário desta família.'
                      : 'Tens permissão apenas para consultar os alimentos.'),
              const SectionHeading('Membros desta família'),
              if (_aCarregarMembros)
                const Center(child: Padding(
                  padding: EdgeInsets.all(14), child: CircularProgressIndicator(),
                ))
              else if (_erroMembros != null)
                InfoBox(_erroMembros!, icon: Icons.error_outline)
              else
                for (final membro in _membros)
                  ActionCard(
                    title: membro.nome,
                    subtitle: membro.papel == 'administrador'
                        ? 'Administrador'
                        : membro.podeEditarInventario ? 'Membro · edição' : 'Membro · consulta',
                  ),
              if (atual.papel == 'administrador') ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _gerirConvites(atual),
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: const Text('Convidar e gerir permissões'),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _abrirPainel(atual),
                icon: const Icon(Icons.dashboard_outlined),
                label: const Text('Abrir painel da família'),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SupabaseEstatisticasScreen(
                      idFamilia: atual.id,
                      nomeFamilia: atual.nome,
                    ),
                  ),
                ),
                icon: const Icon(Icons.bar_chart_outlined),
                label: const Text('Estatísticas da família'),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SupabaseInventoryScreen(familia: atual),
                  ),
                ),
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Abrir inventário'),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SupabaseShoppingScreen(familia: atual),
                  ),
                ),
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Listas de compras'),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SupabaseAlertasScreen(familiaId: atual.id),
                  ),
                ),
                icon: const Icon(Icons.notifications_none_outlined),
                label: const Text('Alertas de validade'),
              ),
              const SizedBox(height: 9),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _aCriar || _aAderir ? null : _aderirComCodigo,
              icon: const Icon(Icons.mark_email_read_outlined),
              label: Text(_aAderir ? 'A aderir...' : 'Aderir a uma família com código'),
            ),
            const SizedBox(height: 10),
            if (!_mostrarFormulario)
              OutlinedButton.icon(
                onPressed: _aCriar ? null : () => setState(() => _mostrarFormulario = true),
                icon: const Icon(Icons.add),
                label: const Text('Criar outra família'),
              ),
            if (_mostrarFormulario) ...[
              const SectionHeading('Criar família'),
              Form(key: _formKey, child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 120,
                    decoration: const InputDecoration(
                      labelText: 'Nome da família',
                      hintText: 'Ex.: Família Silva',
                    ),
                    validator: (v) => v == null || v.trim().length < 2
                        ? 'Introduz pelo menos 2 caracteres.' : null,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _aCriar ? null : _criarFamilia,
                    icon: const Icon(Icons.home_outlined),
                    label: Text(_aCriar ? 'A guardar...' : 'Criar família'),
                  ),
                  if (_familias.isNotEmpty)
                    TextButton(
                      onPressed: _aCriar ? null : () => setState(() => _mostrarFormulario = false),
                      child: const Text('Cancelar'),
                    ),
                ],
              )),
            ],
          ],
        ]),
      ),
    );
  }
}


/// O formulário de código é autónomo para não libertar um controlador
/// antes do fim da animação de saída do diálogo.
class _AderirComCodigoDialog extends StatefulWidget {
  const _AderirComCodigoDialog();

  @override
  State<_AderirComCodigoDialog> createState() => _AderirComCodigoDialogState();
}

class _AderirComCodigoDialogState extends State<_AderirComCodigoDialog> {
  String _codigo = '';
  String? _erro;

  void _confirmar() {
    try {
      final codigo = ConvitesValidacao.codigo(_codigo);
      Navigator.of(context).pop(codigo);
    } on FormatException catch (erro) {
      setState(() => _erro = erro.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Aderir a uma família'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Introduz o código enviado pelo administrador. '
              'Inicia sessão com o mesmo email que recebeu o convite.',
            ),
            const SizedBox(height: 14),
            TextField(
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              maxLength: 20,
              decoration: InputDecoration(
                labelText: 'Código de convite',
                errorText: _erro,
              ),
              onChanged: (valor) => _codigo = valor,
              onSubmitted: (_) => _confirmar(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(onPressed: _confirmar, child: const Text('Aderir')),
        ],
      );
}
