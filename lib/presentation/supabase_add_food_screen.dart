import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import '../services/shopping_service.dart';
import 'common.dart';

/// Regista um novo lote no Supabase. O servidor verifica permissões e família.
class SupabaseAddFoodScreen extends StatefulWidget {
  final FamiliaRemota familia;

  const SupabaseAddFoodScreen({
    super.key,
    required this.familia,
    this.nomeInicial,
    this.categoriaInicial,
    this.unidadeInicial,
    this.quantidadeInicial,
    this.origemArtigoId,
  });

  /// Dados opcionais de um produto da lista de compras.
  final String? nomeInicial;
  final int? categoriaInicial;
  final String? unidadeInicial;
  final double? quantidadeInicial;
  /// Artigo comprado que deu origem a este lote; permite evitar duplicados.
  final int? origemArtigoId;

  @override
  State<SupabaseAddFoodScreen> createState() => _SupabaseAddFoodScreenState();
}

class _SupabaseAddFoodScreenState extends State<SupabaseAddFoodScreen> {
  final InventoryService _service = InventoryService();
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _quantidade = TextEditingController(text: '1');
  final _preco = TextEditingController();

  List<CategoriaRemota> _categorias = [];
  List<LocalRemoto> _locais = [];
  int? _categoriaId;
  int? _localId;
  String _unidade = 'unidade';
  DateTime? _validade;
  bool _aCarregar = true;
  bool _aGuardar = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    if (widget.nomeInicial != null) _nome.text = widget.nomeInicial!;
    if (widget.quantidadeInicial != null) {
      _quantidade.text = widget.quantidadeInicial!.toString();
    }
    if (widget.unidadeInicial != null &&
        {'unidade', 'g', 'kg', 'ml', 'l'}.contains(widget.unidadeInicial)) {
      _unidade = widget.unidadeInicial!;
    }
    _carregarOpcoes();
  }

  @override
  void dispose() {
    _nome.dispose();
    _quantidade.dispose();
    _preco.dispose();
    super.dispose();
  }

  Future<void> _carregarOpcoes() async {
    if (!mounted) return;
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final categorias = await _service.listarCategorias();
      final locais = await _service.listarLocais(widget.familia.id);
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        _locais = locais;
        _categoriaId = categorias.any((c) => c.id == widget.categoriaInicial)
            ? widget.categoriaInicial
            : (categorias.isNotEmpty ? categorias.first.id : null);
        _localId = locais.isNotEmpty ? locais.first.id : null;
        _aCarregar = false;
      });
    } on PostgrestException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.message;
        _aCarregar = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as categorias e os locais.';
        _aCarregar = false;
      });
    }
  }

  Future<void> _escolherValidade() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _validade ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Data de validade do alimento',
      cancelText: 'Cancelar',
      confirmText: 'Escolher',
    );
    if (!mounted || data == null) return;
    setState(() => _validade = data);
  }

  double? _numero(String texto) {
    final value = texto.trim().replaceAll(',', '.');
    return double.tryParse(value);
  }

  String? _validarQuantidade(String? texto) {
    final v = _numero(texto ?? '');
    if (v == null || !v.isFinite || v <= 0 || v >= 10000000) {
      return 'Indica uma quantidade positiva.';
    }
    final casas = (texto ?? '').trim().replaceAll(',', '.').split('.');
    if (casas.length == 2 && casas.last.replaceAll(RegExp(r'0+$'), '').length > 3) {
      return 'Usa no máximo 3 casas decimais.';
    }
    return null;
  }

  String? _validarPreco(String? texto) {
    if (texto == null || texto.trim().isEmpty) return null;
    final v = _numero(texto);
    if (v == null || !v.isFinite || v < 0 || v >= 100000000) {
      return 'Introduz um preço válido.';
    }
    final casas = texto.trim().replaceAll(',', '.').split('.');
    if (casas.length == 2 && casas.last.replaceAll(RegExp(r'0+$'), '').length > 2) {
      return 'Usa no máximo 2 casas decimais.';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate() || _categoriaId == null || _localId == null) {
      return;
    }
    setState(() => _aGuardar = true);
    try {
      final origem = widget.origemArtigoId;
      if (origem != null) {
        await ShoppingService().registarCompraNoInventario(
          artigoId: origem,
          localId: _localId!,
          validade: _validade,
          precoTotal: _preco.text.trim().isEmpty ? null : _numero(_preco.text),
        );
      } else {
        await _service.adicionarAlimento(
          familiaId: widget.familia.id,
          nomeProduto: _nome.text,
          categoriaId: _categoriaId!,
          unidade: _unidade,
          localId: _localId!,
          quantidade: _numero(_quantidade.text)!,
          validade: _validade,
          precoTotal: _preco.text.trim().isEmpty ? null : _numero(_preco.text),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(erro.message),
      ));
    } on FormatException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(erro.message),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível guardar o alimento. Tenta novamente.'),
      ));
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  String get _textoValidade {
    final d = _validade;
    if (d == null) return 'Não indicada';
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.origemArtigoId == null
        ? 'Adicionar alimento' : 'Registar compra no inventário')),
    body: SafeArea(child: ContentList(children: [
      SectionHeading('Registar no inventário',
        subtitle: 'Família: ${widget.familia.nome}'),
      if (_aCarregar) ...[
        const SizedBox(height: 48),
        const Center(child: CircularProgressIndicator()),
      ] else if (_erro != null) ...[
        InfoBox(_erro!, icon: Icons.error_outline),
        FilledButton(onPressed: _carregarOpcoes, child: const Text('Tentar novamente')),
      ] else if (_categorias.isEmpty || _locais.isEmpty) ...[
        const InfoBox('Faltam categorias ou locais de armazenamento. '
            'Confirma que executaste o SQL da versão 0.3 e que a família tem locais.'),
      ] else ...[
        if (widget.origemArtigoId != null)
          const InfoBox('Os dados do produto e a quantidade vêm da lista de compras. '
              'Escolhe o local, a validade e o preço. Este artigo só pode ser '
              'associado ao inventário uma vez.')
        else
          const InfoBox('Cada registo cria um lote com a sua quantidade e validade. '
              'Se adicionares o mesmo produto com outra data, os lotes ficam separados.'),
        Form(key: _formKey, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nome,
              enabled: widget.origemArtigoId == null && !_aGuardar,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome do alimento', hintText: 'Ex.: Leite meio-gordo',
              ),
              validator: (v) => v == null || v.trim().length < 2
                  ? 'Escreve pelo menos 2 caracteres.' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _categoriaId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoria'),
              items: _categorias.map((c) => DropdownMenuItem<int>(
                value: c.id, child: Text(c.nome),
              )).toList(),
              onChanged: (_aGuardar || widget.origemArtigoId != null)
                  ? null : (v) => setState(() => _categoriaId = v),
              validator: (v) => v == null ? 'Seleciona uma categoria.' : null,
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(flex: 2, child: TextFormField(
                controller: _quantidade,
                enabled: widget.origemArtigoId == null && !_aGuardar,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantidade'),
                validator: _validarQuantidade,
              )),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: DropdownButtonFormField<String>(
                initialValue: _unidade,
                decoration: const InputDecoration(labelText: 'Unidade'),
                items: const [
                  DropdownMenuItem(value: 'unidade', child: Text('Unidade')),
                  DropdownMenuItem(value: 'g', child: Text('g')),
                  DropdownMenuItem(value: 'kg', child: Text('kg')),
                  DropdownMenuItem(value: 'ml', child: Text('ml')),
                  DropdownMenuItem(value: 'l', child: Text('l')),
                ],
                onChanged: (_aGuardar || widget.origemArtigoId != null)
                    ? null : (v) {
                  if (v != null) setState(() => _unidade = v);
                },
              )),
            ]),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _localId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Local de armazenamento'),
              items: _locais.map((l) => DropdownMenuItem<int>(
                value: l.id, child: Text(l.nome),
              )).toList(),
              onChanged: _aGuardar ? null : (v) => setState(() => _localId = v),
              validator: (v) => v == null ? 'Seleciona um local.' : null,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _aGuardar ? null : _escolherValidade,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text('Validade: $_textoValidade'),
            ),
            if (_validade != null)
              TextButton.icon(
                onPressed: _aGuardar ? null : () => setState(() => _validade = null),
                icon: const Icon(Icons.clear),
                label: const Text('Remover validade'),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _preco,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Preço total do lote (opcional)',
                suffixText: '€',
              ),
              validator: _validarPreco,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _aGuardar ? null : _guardar,
              icon: const Icon(Icons.save_outlined),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Text(_aGuardar ? 'A guardar...' : 'Guardar alimento'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        )),
      ],
    ])),
  );
}
