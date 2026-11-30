import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// Autenticação Supabase. O inventário mantém-se local nesta etapa do MVP.
class SupabaseAccessScreen extends StatefulWidget {
  const SupabaseAccessScreen({super.key});

  @override
  State<SupabaseAccessScreen> createState() => _SupabaseAccessScreenState();
}

class _SupabaseAccessScreenState extends State<SupabaseAccessScreen> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _palavraPasse = TextEditingController();
  final _auth = AuthService();
  bool _registo = false;
  bool _aGuardar = false;
  bool _ocultarSenha = true;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _palavraPasse.dispose();
    super.dispose();
  }

  Future<void> _submeter() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _aGuardar = true);
    try {
      if (_registo) {
        final resposta = await _auth.registar(
          nome: _nome.text,
          email: _email.text,
          password: _palavraPasse.text,
        );
        if (!mounted) return;
        final mensagem = resposta.session == null
            ? 'Conta criada. Consulta o email para a confirmação.'
            : 'Conta criada! Sessão iniciada.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensagem)),
        );
      } else {
        await _auth.entrar(
          email: _email.text,
          password: _palavraPasse.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sessão iniciada com sucesso.')),
        );
      }
      // O SessionGate observa o Supabase Auth e muda de ecrã automaticamente.
    } on AuthException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível comunicar com o servidor.'),
      ));
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(title: const Text('ChompClock')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.schedule, size: 52, color: Color(0xFF525B66)),
                    const SizedBox(height: 22),
                    Text(
                      _registo ? 'Criar conta' : 'Bem-vindo à ChompClock',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text('Organiza os alimentos da tua casa.'),
                    const SizedBox(height: 30),
                    if (_registo) ...[
                      TextFormField(
                        controller: _nome,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 120,
                        decoration: const InputDecoration(labelText: 'Nome'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Indica o teu nome.' : null,
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) => v == null ||
                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                          ? 'Introduz um email válido.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _palavraPasse,
                      obscureText: _ocultarSenha,
                      decoration: InputDecoration(
                        labelText: 'Palavra-passe',
                        suffixIcon: IconButton(
                          icon: Icon(_ocultarSenha ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _ocultarSenha = !_ocultarSenha),
                        ),
                      ),
                      validator: (v) => v == null || v.length < 6
                          ? 'Introduz pelo menos 6 caracteres.' : null,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _aGuardar ? null : _submeter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(_aGuardar
                            ? 'Aguarda...' : _registo ? 'Criar conta' : 'Iniciar sessão'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _aGuardar ? null : () => setState(() => _registo = !_registo),
                      child: Text(_registo ? 'Já tenho conta' : 'Ainda não tenho conta'),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Nesta etapa, o login usa Supabase Auth. Depois de entrares, '
                      'o inventário continua a usar os perfis locais de demonstração.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Color(0xFF707781)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
