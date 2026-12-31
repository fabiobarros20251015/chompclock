import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import '../services/shopping_service.dart';
import 'common.dart';
import 'supabase_add_food_screen.dart';

/// Artigos de uma lista partilhada. Os controlos editáveis respeitam a RLS.
class SupabaseShoppingListScreen extends StatefulWidget {
  const SupabaseShoppingListScreen({
    super.key,
    required this.familia,
    required this.lista,
  });

  final FamiliaRemota familia;
  final ListaComprasRemota lista;

  @override
  State<SupabaseShoppingListScreen> createState() => _SupabaseShoppingListScreenState();
}

class _SupabaseShoppingListScreenState extends State<SupabaseShoppingListScreen> {
  final _service = ShoppingService();
  final _inventory = InventoryService();
  List<ArtigoCompraRemoto> _artigos = [];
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
      final itens = await _service.listarArtigos(widget.lista.id);
      if (!mounted) return;
      setState(() => _artigos = itens);
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar os artigos desta lista.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _adicionar() async {
    List<CategoriaRemota> categorias;
    try {
      categorias = await _inventory.listarCategorias();
    } on PostgrestException catch (e) {
      _mensagem(e.message);
      return;
    } catch (_) {
      _mensagem('Não foi possível carregar as categorias.');
      return;
    }
    if (!mounted) return;
    if (categorias.isEmpty) {
      _mensagem('Ainda não há categorias disponíveis.');
      return;
    }

    // A janela gere os campos até sair efetivamente da árvore de widgets.
    // Evita eliminar controllers de um diálogo ainda em transição.
    final pedido = await showDialog<_NovoArtigo>(
      context: context,
      builder: (_) => _NovoArtigoDialog(categorias: categorias),
    );
    if (pedido == null || !mounted) return;

    setState(() => _aGuardar = true);
    try {
      await _service.adicionarArtigo(
        listaId: widget.lista.id,
        nomeProduto: pedido.nome,
        categoriaId: pedido.categoriaId,
        unidade: pedido.unidade,
        quantidadeTexto: pedido.quantidade,
      );
      await _carregar();
      _mensagem('Produto adicionado à lista.');
    } on PostgrestException catch (e) {
      _mensagem(e.message);
    } on FormatException catch (e) {
      _mensagem(e.message);
    } catch (_) {
      _mensagem('Não foi possível adicionar o produto.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Future<void> _alterarComprado(ArtigoCompraRemoto artigo, bool comprado) async {
    if (_aGuardar || !_podeEditar) return;
    if (artigo.registadoNoInventario && !comprado) {
      _mensagem('O artigo já está ligado ao inventário e não pode voltar a pendente.');
      return;
    }
    setState(() => _aGuardar = true);
    try {
      await _service.definirComprado(artigo.id, comprado);
      await _carregar();
      if (!mounted) return;
      if (comprado && !artigo.registadoNoInventario) {
        final adicionar = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Produto comprado'),
            content: const Text('Queres registá-lo também no inventário? '
              'Podes indicar o local, a validade e o preço antes de guardar.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                child: const Text('Agora não')),
              FilledButton(onPressed: () => Navigator.pop(context, true),
                child: const Text('Adicionar ao inventário')),
            ],
          ),
        );
        if (adicionar == true && mounted) await _enviarParaInventario(artigo);
      }
    } on PostgrestException catch (e) {
      _mensagem(e.message);
    } catch (_) {
      _mensagem('Não foi possível atualizar o estado do produto.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Future<void> _enviarParaInventario(ArtigoCompraRemoto artigo) async {
    if (!mounted || !_podeEditar) return;
    if (!artigo.comprado) {
      _mensagem('Marca primeiro o artigo como comprado.');
      return;
    }
    if (artigo.registadoNoInventario) {
      _mensagem('Este produto já foi registado no inventário.');
      return;
    }
    final criado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => SupabaseAddFoodScreen(
        familia: widget.familia,
        nomeInicial: artigo.nome,
        categoriaInicial: artigo.categoriaId,
        unidadeInicial: artigo.unidade,
        quantidadeInicial: artigo.quantidade,
        origemArtigoId: artigo.id,
      )),
    );
    if (!mounted) return;
    await _carregar();
    if (criado == true) _mensagem('Compra registada no inventário sem duplicação.');
  }

  Future<void> _remover(ArtigoCompraRemoto artigo) async {
    if (_aGuardar || !_podeEditar) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover produto'),
        content: Text('Remover ${artigo.nome} desta lista?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover')),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _aGuardar = true);
    try {
      await _service.removerArtigo(artigo.id);
      await _carregar();
    } on PostgrestException catch (e) {
      _mensagem(e.message);
    } catch (_) {
      _mensagem('Não foi possível remover o produto.');
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  void _mensagem(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final pendentes = _artigos.where((artigo) => !artigo.comprado).length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.lista.titulo), actions: [
        IconButton(tooltip: 'Atualizar lista',
          onPressed: _aCarregar || _aGuardar ? null : _carregar,
          icon: const Icon(Icons.refresh)),
      ]),
      body: SafeArea(child: ContentList(children: [
        SectionHeading('Lista partilhada', subtitle: widget.familia.nome),
        if (!_podeEditar)
          const InfoBox('Tens permissão de consulta. Não podes alterar os artigos.'),
        if (_aCarregar)
          const Center(child: Padding(padding: EdgeInsets.all(28),
            child: CircularProgressIndicator()))
        else if (_erro != null) ...[
          InfoBox(_erro!, icon: Icons.error_outline),
          FilledButton(onPressed: _carregar, child: const Text('Tentar novamente')),
        ] else ...[
          InfoBox('$pendentes produto(s) por comprar · ${_artigos.length} no total'),
          if (_artigos.isEmpty)
            const EmptyState('Lista vazia', 'Adiciona os alimentos que faltam em casa.'),
          for (final artigo in _artigos)
            SurfaceCard(child: Row(children: [
              Checkbox(
                value: artigo.comprado,
                onChanged: !_podeEditar || _aGuardar || artigo.registadoNoInventario
                    ? null : (valor) {
                        if (valor != null) _alterarComprado(artigo, valor);
                      },
              ),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(artigo.nome, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: artigo.comprado ? TextDecoration.lineThrough : null,
                  )),
                  const SizedBox(height: 4),
                  Text('${_formatarQuantidade(artigo.quantidade)} ${artigo.unidade}'
                       '${artigo.registadoNoInventario ? ' · No inventário' : artigo.comprado ? ' · Comprado' : ''}',
                    style: Theme.of(context).textTheme.bodySmall),
                ],
              )),
              if (_podeEditar && !artigo.registadoNoInventario)
                PopupMenuButton<String>(
                tooltip: 'Opções do artigo',
                onSelected: (acao) {
                  if (acao == 'remover') _remover(artigo);
                  if (acao == 'inventario') _enviarParaInventario(artigo);
                },
                itemBuilder: (context) => [
                  if (artigo.comprado && !artigo.registadoNoInventario)
                    const PopupMenuItem(value: 'inventario',
                      child: Text('Adicionar ao inventário')),
                  if (!artigo.registadoNoInventario)
                    const PopupMenuItem(value: 'remover', child: Text('Remover')),
                ],
              ),
            ])),
          if (_podeEditar) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _aGuardar ? null : _adicionar,
              icon: const Icon(Icons.add_shopping_cart_outlined),
              label: Text(_aGuardar ? 'A guardar...' : 'Adicionar produto'),
            ),
          ],
        ],
      ])),
    );
  }

  static String _formatarQuantidade(double valor) {
    if (valor == valor.roundToDouble()) return valor.toStringAsFixed(0);
    return valor.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '').replaceAll('.', ',');
  }
}

class _NovoArtigo {
  const _NovoArtigo({
    required this.nome,
    required this.categoriaId,
    required this.unidade,
    required this.quantidade,
  });

  final String nome;
  final int categoriaId;
  final String unidade;
  final String quantidade;
}

/// Os dados do artigo são recolhidos num diálogo autónomo.
/// Sem controllers partilhados com o ecrã, a animação de fecho é segura.
class _NovoArtigoDialog extends StatefulWidget {
  const _NovoArtigoDialog({required this.categorias});

  final List<CategoriaRemota> categorias;

  @override
  State<_NovoArtigoDialog> createState() => _NovoArtigoDialogState();
}

class _NovoArtigoDialogState extends State<_NovoArtigoDialog> {
  String _nome = '';
  String _quantidade = '1';
  late int _categoriaId;
  String _unidade = 'unidade';
  String? _erro;

  @override
  void initState() {
    super.initState();
    _categoriaId = widget.categorias.first.id;
  }

  void _confirmar() {
    try {
      ComprasValidacao.validarNome(_nome);
      ComprasValidacao.quantidade(_quantidade);
      Navigator.of(context).pop(_NovoArtigo(
        nome: _nome.trim(),
        categoriaId: _categoriaId,
        unidade: _unidade,
        quantidade: _quantidade.trim(),
      ));
    } on FormatException catch (erro) {
      setState(() => _erro = erro.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Adicionar produto'),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              autofocus: true,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Alimento'),
              onChanged: (valor) => _nome = valor,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _categoriaId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoria'),
              items: widget.categorias.map((categoria) => DropdownMenuItem<int>(
                value: categoria.id,
                child: Text(categoria.nome),
              )).toList(),
              onChanged: (valor) {
                if (valor != null) _categoriaId = valor;
              },
            ),
            const SizedBox(height: 12),
            TextField(
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantidade'),
              onChanged: (valor) => _quantidade = valor,
              controller: _quantidadeController,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _unidade,
              decoration: const InputDecoration(labelText: 'Unidade de medida'),
              items: ComprasValidacao.unidades.map((unidade) => DropdownMenuItem<String>(
                value: unidade,
                child: Text(unidade),
              )).toList(),
              onChanged: (valor) {
                if (valor != null) _unidade = valor;
              },
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              Text(_erro!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirmar, child: const Text('Adicionar')),
    ],
  );

  // Pertence ao diálogo; é libertado apenas depois de a rota terminar.
  final TextEditingController _quantidadeController = TextEditingController(text: '1');

  @override
  void dispose() {
    _quantidadeController.dispose();
    super.dispose();
  }
}
