import 'package:flutter/material.dart';

import '../domain/alerta_validade.dart';
import '../services/supabase_alertas_service.dart';

/// Mostra os alertas reais dos lotes de uma família já selecionada.
class SupabaseAlertasScreen extends StatefulWidget {
  const SupabaseAlertasScreen({
    super.key,
    this.familiaId,
  });

  final int? familiaId;

  @override
  State<SupabaseAlertasScreen> createState() => _SupabaseAlertasScreenState();
}

class _SupabaseAlertasScreenState extends State<SupabaseAlertasScreen> {
  static const Color _fundo = Color(0xFFF7F8F9);
  static const Color _texto = Color(0xFF292F36);
  static const Color _cinza = Color(0xFF525B66);
  static const Color _secundario = Color(0xFF707781);

  final SupabaseAlertasService _servico = SupabaseAlertasService();

  List<AlertaValidade> _alertas = const [];
  int _dias = 3;
  bool _aCarregar = true;
  bool _soPorLer = false;
  bool _aMarcar = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final dados = await _servico.listar(
        familiaId: widget.familiaId,
        diasAntecedencia: _dias,
      );
      if (!mounted) return;
      setState(() => _alertas = dados);
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = _mensagemErro(e));
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  String _mensagemErro(Object erro) {
    final texto = erro.toString();
    // Evita mostrar informações técnicas demasiado longas na interface.
    if (texto.contains('does not exist') || texto.contains('PGRST202')) {
      return 'Falta instalar o script SQL da versão 0.6 no Supabase.';
    }
    if (texto.contains('42501') || texto.contains('acesso a esta familia')) {
      return 'A tua conta não tem acesso a esta família.';
    }
    return 'Não foi possível consultar os alertas. Verifica a ligação ao Supabase.';
  }

  Future<void> _marcarComoLido(AlertaValidade alerta) async {
    if (_aMarcar || alerta.estaLido) return;
    setState(() => _aMarcar = true);
    try {
      final sucesso = await _servico.marcarLido(alerta.idAlerta);
      if (!mounted) return;
      if (!sucesso) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar o aviso.')),
        );
        return;
      }
      setState(() {
        _alertas = _alertas
            .map((a) => a.idAlerta == alerta.idAlerta
                ? a.copiarCom(estado: 'lido')
                : a)
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_mensagemErro(e))),
      );
    } finally {
      if (mounted) setState(() => _aMarcar = false);
    }
  }

  Widget _cartao(AlertaValidade alerta) {
    final urgente = alerta.diasRestantes <= 0;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E8EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  urgente ? Icons.warning_amber_outlined : Icons.schedule_outlined,
                  color: _cinza,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alerta.nomeProduto,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _texto,
                    ),
                  ),
                ),
                if (alerta.estaLido)
                  const Icon(Icons.done_all, size: 20, color: _secundario),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              alerta.situacao,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _cinza,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${alerta.quantidadeFormatada} · ${alerta.nomeLocal} · ${alerta.nomeFamilia}',
              style: const TextStyle(color: _secundario),
            ),
            Text(
              'Validade: ${alerta.validadeFormatada}',
              style: const TextStyle(color: _secundario),
            ),
            if (!alerta.estaLido) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _aMarcar ? null : () => _marcarComoLido(alerta),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Marcar como lido'),
                  style: TextButton.styleFrom(foregroundColor: _cinza),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = _soPorLer
        ? _alertas.where((a) => !a.estaLido).toList()
        : _alertas;
    final porLer = _alertas.where((a) => !a.estaLido).length;

    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        title: const Text('Alertas de validade'),
        backgroundColor: Colors.white,
        foregroundColor: _texto,
        actions: [
          IconButton(
            tooltip: 'Atualizar alertas',
            onPressed: _aCarregar ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const Text(
              'Alimentos a consumir primeiro',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _texto,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Os avisos são calculados com base nos lotes do inventário.',
              style: TextStyle(color: _secundario),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final dias in [1, 3, 7, 14])
                  ChoiceChip(
                    label: Text('$dias ${dias == 1 ? 'dia' : 'dias'}'),
                    selected: _dias == dias,
                    onSelected: _aCarregar
                        ? null
                        : (_) {
                            setState(() => _dias = dias);
                            _carregar();
                          },
                    selectedColor: const Color(0xFFE3E6EA),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '$porLer por ler',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _texto,
                  ),
                ),
                const Spacer(),
                FilterChip(
                  label: const Text('Só por ler'),
                  selected: _soPorLer,
                  onSelected: (valor) => setState(() => _soPorLer = valor),
                  selectedColor: const Color(0xFFE3E6EA),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_aCarregar)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: _cinza)),
              )
            else if (_erro != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(_erro!, style: const TextStyle(color: _texto)),
              ),
              OutlinedButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ] else if (visiveis.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _soPorLer
                      ? 'Não existem avisos por ler.'
                      : 'Não há alimentos a expirar neste intervalo.',
                  style: const TextStyle(color: _secundario),
                ),
              )
            else
              ...visiveis.map(_cartao),
            const SizedBox(height: 24),
            const Text(
              'Os avisos são atualizados ao abrir ou atualizar este ecrã. '
              'Ainda não são notificações do sistema Android.',
              style: TextStyle(fontSize: 12, color: _secundario),
            ),
          ],
        ),
      ),
    );
  }
}
