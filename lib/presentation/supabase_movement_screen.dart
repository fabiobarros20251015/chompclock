import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import 'common.dart';

/// Formulário de consumo/desperdício de um lote real no Supabase.
class SupabaseMovementScreen extends StatefulWidget {
  final FamiliaRemota familia;
  final ItemInventarioRemoto item;
  final bool desperdicio;

  const SupabaseMovementScreen({
    super.key,
    required this.familia,
    required this.item,
    required this.desperdicio,
  });

  @override
  State<SupabaseMovementScreen> createState() => _SupabaseMovementScreenState();
}

class _SupabaseMovementScreenState extends State<SupabaseMovementScreen> {
  final InventoryService _service = InventoryService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _quantidade = TextEditingController();
  List<MotivoDesperdicioRemoto> _motivos = [];
  int? _motivoId;
  bool _aCarregar = false;
  bool _aGuardar = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    if (widget.desperdicio) _carregarMotivos();
  }

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _carregarMotivos() async {
    setState(() { _aCarregar = true; _erro = null; });
    try {
      final motivos = await _service.listarMotivosDesperdicio();
      if (!mounted) return;
      setState(() {
        _motivos = motivos;
        _motivoId = motivos.isNotEmpty ? motivos.first.id : null;
      });
    } on PostgrestException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar os motivos.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  double? _lerQuantidade() =>
      double.tryParse(_quantidade.text.trim().replaceAll(',', '.'));

  String? _validarQuantidade(String? texto) {
    final quantidade = _lerQuantidade();
    if (quantidade == null || !quantidade.isFinite || quantidade <= 0) {
      return 'Introduz uma quantidade superior a zero.';
    }
    if (quantidade >= 10000000) return 'Quantidade demasiado elevada.';
    if ((quantidade * 1000 - (quantidade * 1000).round()).abs() > 0.000001) {
      return 'Utiliza no máximo 3 casas decimais.';
    }
    if (quantidade > widget.item.quantidade) {
      return 'Quantidade acima do stock apresentado.';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.desperdicio && _motivoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Seleciona um motivo de desperdício.'),
      ));
      return;
    }
    if (_aGuardar) return;
    setState(() => _aGuardar = true);
    try {
      if (widget.desperdicio) {
        await _service.registarDesperdicio(
          familiaId: widget.familia.id,
          itemId: widget.item.id,
          quantidade: _lerQuantidade()!,
          motivoId: _motivoId!,
        );
      } else {
        await _service.registarConsumo(
          familiaId: widget.familia.id,
          itemId: widget.item.id,
          quantidade: _lerQuantidade()!,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)),
      );
    } on FormatException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível registar a operação. Tenta novamente.'),
      ));
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.desperdicio
        ? 'Registar desperdício' : 'Registar consumo')),
    body: SafeArea(child: ContentList(children: [
      SectionHeading(widget.item.produto,
        subtitle: 'Família: ${widget.familia.nome}'),
      InfoBox('Disponível: ${widget.item.quantidade.toString().replaceAll('.', ',')} '
          '${widget.item.unidade}. O saldo é atualizado automaticamente.'),
      if (_aCarregar)
        const Center(child: CircularProgressIndicator())
      else if (_erro != null) ...[
        InfoBox(_erro!, icon: Icons.error_outline),
        FilledButton(onPressed: _carregarMotivos,
          child: const Text('Voltar a tentar')),
      ] else if (widget.desperdicio && _motivos.isEmpty)
        const InfoBox('Não há motivos disponíveis. Confirma o SQL da versão 0.4.')
      else ...[
        Form(key: _formKey, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _quantidade,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.desperdicio
                    ? 'Quantidade desperdiçada' : 'Quantidade consumida',
                suffixText: widget.item.unidade,
                hintText: 'Ex.: 1 ou 0,250',
              ),
              validator: _validarQuantidade,
            ),
            if (widget.desperdicio) ...[
              const SizedBox(height: 18),
              DropdownButtonFormField<int>(
                initialValue: _motivoId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Motivo do desperdício'),
                items: _motivos.map((m) => DropdownMenuItem<int>(
                  value: m.id, child: Text(m.descricao, overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: _aGuardar ? null : (value) =>
                    setState(() => _motivoId = value),
                validator: (value) => value == null
                    ? 'Seleciona um motivo.' : null,
              ),
            ],
            const SizedBox(height: 16),
            const InfoBox('A operação regista a quantidade, o utilizador e a data. '
                'Não é possível retirar mais do que o stock disponível.'),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _aGuardar ? null : _guardar,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(_aGuardar ? 'A guardar...' : 'Confirmar operação'),
            ),
          ],
        )),
      ],
    ])),
  );
}
