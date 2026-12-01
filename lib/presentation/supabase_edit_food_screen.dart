import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import 'common.dart';

/// Edição de metadados do lote. O stock muda só através de movimentos.
class SupabaseEditFoodScreen extends StatefulWidget {
  final FamiliaRemota familia;
  final ItemInventarioRemoto item;

  const SupabaseEditFoodScreen({
    super.key,
    required this.familia,
    required this.item,
  });

  @override
  State<SupabaseEditFoodScreen> createState() => _SupabaseEditFoodScreenState();
}

class _SupabaseEditFoodScreenState extends State<SupabaseEditFoodScreen> {
  final InventoryService _service = InventoryService();
  final _formKey = GlobalKey<FormState>();
  final _preco = TextEditingController();
  List<LocalRemoto> _locais = [];
  int? _localId;
  DateTime? _validade;
  bool _aCarregar = true;
  bool _aGuardar = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _localId = widget.item.localId;
    _validade = widget.item.validade;
    if (widget.item.precoTotal != null) {
      _preco.text = widget.item.precoTotal!.toStringAsFixed(2).replaceAll('.', ',');
    }
    _carregarLocais();
  }

  @override
  void dispose() {
    _preco.dispose();
    super.dispose();
  }

  Future<void> _carregarLocais() async {
    setState(() { _aCarregar = true; _erro = null; });
    try {
      final locais = await _service.listarLocais(widget.familia.id);
      if (!mounted) return;
      setState(() {
        _locais = locais;
        if (!locais.any((l) => l.id == _localId)) {
          _localId = locais.isNotEmpty ? locais.first.id : null;
        }
      });
    } on PostgrestException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar os locais.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _validade ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Prazo de validade',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (mounted && data != null) setState(() => _validade = data);
  }

  String get _dataFormatada {
    final d = _validade;
    if (d == null) return 'Não indicada';
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  String? _validarPreco(String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    final n = double.tryParse(valor.trim().replaceAll(',', '.'));
    if (n == null || !n.isFinite || n < 0 || n >= 100000000) {
      return 'Indica um preço válido.';
    }
    if ((n * 100 - (n * 100).round()).abs() > 0.000001) {
      return 'Usa no máximo 2 casas decimais.';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate() || _localId == null || _aGuardar) return;
    setState(() => _aGuardar = true);
    try {
      final p = _preco.text.trim();
      await _service.atualizarDetalhesLote(
        familiaId: widget.familia.id,
        itemId: widget.item.id,
        localId: _localId!,
        validade: _validade,
        precoTotal: p.isEmpty ? null : double.parse(p.replaceAll(',', '.')),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (erro) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)));
    } on FormatException catch (erro) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível atualizar o alimento.'),
      ));
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar alimento')),
    body: SafeArea(child: ContentList(children: [
      SectionHeading(widget.item.produto,
        subtitle: 'Família: ${widget.familia.nome}'),
      const InfoBox('Podes alterar o local, a validade e o preço original do lote. '
          'Para alterar a quantidade, regista um consumo ou desperdício.'),
      if (_aCarregar)
        const Center(child: CircularProgressIndicator())
      else if (_erro != null) ...[
        InfoBox(_erro!, icon: Icons.error_outline),
        FilledButton(onPressed: _carregarLocais,
          child: const Text('Voltar a tentar')),
      ] else if (_locais.isEmpty)
        const InfoBox('Esta família ainda não tem locais de armazenamento.')
      else Form(key: _formKey, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _aGuardar ? null : _escolherData,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text('Validade: $_dataFormatada'),
          ),
          if (_validade != null)
            TextButton.icon(
              onPressed: _aGuardar ? null : () => setState(() => _validade = null),
              icon: const Icon(Icons.close),
              label: const Text('Remover validade'),
            ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _preco,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Preço original do lote (opcional)', suffixText: '€',
            ),
            validator: _validarPreco,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _aGuardar ? null : _guardar,
            icon: const Icon(Icons.save_outlined),
            label: Text(_aGuardar ? 'A guardar...' : 'Guardar alterações'),
          ),
        ],
      )),
    ])),
  );
}
