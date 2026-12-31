import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/shopping_service.dart';
import 'common.dart';
import 'supabase_shopping_list_screen.dart';

/// Lista de compras partilhadas da família autenticada.
class SupabaseShoppingScreen extends StatefulWidget {
  const SupabaseShoppingScreen({super.key, required this.familia});

  final FamiliaRemota familia;

  @override
  State<SupabaseShoppingScreen> createState() => _SupabaseShoppingScreenState();
}

class _SupabaseShoppingScreenState extends State<SupabaseShoppingScreen> {
  final _service = ShoppingService();
  final _familyService = FamilyService();
  List<ListaComprasRemota> _listas = [];
  bool _aCarregar = true;
  bool _aGuardar = false;
  String? _erro;

  bool get _podeEditar => widget.familia.papel == 'administrador' ||
      widget.familia.podeEditarInventario;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() { _aCarregar = true; _erro = null; });
    try {
      final listas = await _service.listarListas(widget.familia.id);
      if (!mounted) return;
      setState(() => _listas = listas);
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar as listas de compras.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _criarLista() async {
    // O formulário gere o ciclo de vida dos seus campos no próprio diálogo.
    // Evita libertar controladores enquanto a animação de saída ainda decorre.
    final titulo = await showDialog<String>(
      context: context,
      builder: (_) => const _NovaListaDialog(),
    );
    if (titulo == null || !mounted) return;
    setState(() => _aGuardar = true);
    try {
      final idUtilizador = await _familyService.garantirPerfil();
      await _service.criarLista(
        familiaId: widget.familia.id,
        utilizadorId: idUtilizador,
        titulo: titulo,
      );
      await _carregar();
      _mensagem('Lista criada. Toca na lista para a abrir.');
    } on PostgrestException catch (e) {
      _mensagem(e.message);
    } on FormatException catch (e) {
      _mensagem(e.message);
    } catch (_) {
      _mensagem('Não foi possível criar a lista.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Future<void> _abrirLista(ListaComprasRemota lista) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SupabaseShoppingListScreen(
        familia: widget.familia,
        lista: lista,
      ),
    ));
    if (mounted) await _carregar();
  }

  void _mensagem(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Listas de compras'), actions: [
      IconButton(
        tooltip: 'Atualizar',
        onPressed: _aCarregar ? null : _carregar,
        icon: const Icon(Icons.refresh),
      ),
    ]),
    body: SafeArea(child: ContentList(children: [
      SectionHeading('Compras da família', subtitle: widget.familia.nome),
      if (!_podeEditar)
        const InfoBox('Tens acesso de consulta. Só os membros autorizados podem alterar as compras.'),
      if (_aCarregar)
        const Center(child: Padding(padding: EdgeInsets.all(28),
          child: CircularProgressIndicator()))
      else if (_erro != null) ...[
        InfoBox(_erro!, icon: Icons.error_outline),
        FilledButton(onPressed: _carregar, child: const Text('Tentar novamente')),
      ] else ...[
        if (_listas.isEmpty)
          const EmptyState('Ainda não há listas',
            'Cria uma lista para planear as próximas compras em família.'),
        for (final lista in _listas)
          ActionCard(
            title: lista.titulo,
            subtitle: 'Partilhada com os membros da família',
            onTap: () => _abrirLista(lista),
          ),
        if (_podeEditar) ...[
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _aGuardar ? null : _criarLista,
            icon: const Icon(Icons.add),
            label: Text(_aGuardar ? 'A guardar...' : 'Criar lista de compras'),
          ),
        ],
      ],
    ])),
  );
}

/// Diálogo que gere os seus próprios campos durante toda a transição de saída.
/// Não utiliza controllers libertados pelo ecrã pai após Navigator.pop().
class _NovaListaDialog extends StatefulWidget {
  const _NovaListaDialog();

  @override
  State<_NovaListaDialog> createState() => _NovaListaDialogState();
}

class _NovaListaDialogState extends State<_NovaListaDialog> {
  String _titulo = '';
  String? _erro;

  void _confirmar() {
    final nome = _titulo.trim();
    if (nome.length < 2) {
      setState(() => _erro = 'Introduz pelo menos 2 caracteres.');
      return;
    }
    if (nome.length > 120) {
      setState(() => _erro = 'O nome não pode exceder 120 caracteres.');
      return;
    }
    Navigator.of(context).pop(nome);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nova lista de compras'),
    content: TextField(
      autofocus: true,
      maxLength: 120,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: 'Nome da lista', errorText: _erro),
      onChanged: (valor) {
        _titulo = valor;
        if (_erro != null) setState(() => _erro = null);
      },
      onSubmitted: (_) => _confirmar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirmar, child: const Text('Criar')),
    ],
  );
}
