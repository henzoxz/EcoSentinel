import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const EcoSentinelApp());
}

// ==========================================
// MODELOS DE DADOS
// ==========================================
class Denuncia {
  final String id;
  final String tipo;
  final String localizacao;
  final String descricao;
  final String status;
  final String data;
  final int pontos; // <-- Novo campo

  Denuncia({
    required this.id,
    required this.tipo,
    required this.localizacao,
    required this.descricao,
    required this.status,
    required this.data,
    this.pontos = 10, // <-- Valor padrão
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tipo': tipo,
      'localizacao': localizacao,
      'descricao': descricao,
      'status': status,
      'data': data,
      'pontos': pontos, // <-- Incluído no mapa
    };
  }

  factory Denuncia.fromMap(Map<String, dynamic> map) {
    return Denuncia(
      id: map['id'] ?? '',
      tipo: map['tipo'] ?? '',
      localizacao: map['localizacao'] ?? '',
      descricao: map['descricao'] ?? '',
      status: map['status'] ?? 'Pendente',
      data: map['data'] ?? '',
      pontos: map['pontos'] ?? 10, // <-- Lido do mapa
    );
  }
}

class AlertaAmbiental {
  final String titulo;
  final String local;
  final String distancia;
  final String nivel;
  AlertaAmbiental(
      {required this.titulo,
      required this.local,
      required this.distancia,
      required this.nivel});
}

// ==========================================
// APLICATIVO PRINCIPAL (ESTADO GLOBAL)
// ==========================================
class EcoSentinelApp extends StatefulWidget {
  const EcoSentinelApp({super.key});

  @override
  State<EcoSentinelApp> createState() => _EcoSentinelAppState();
}

class _EcoSentinelAppState extends State<EcoSentinelApp> {
  List<Denuncia> _minhasDenuncias = [];

  int get totalEcoPontos {
    return _minhasDenuncias.fold(0, (sum, item) {
      int valor = item.status == 'Concluído' ? 50 : 10;
      return sum + valor;
    });
  }

  final List<AlertaAmbiental> _alertasPublicos = [
    AlertaAmbiental(
        titulo: 'Queimada Detectada',
        local: 'Fazenda Rio Verde',
        distancia: '1km de você',
        nivel: 'Alto'),
    AlertaAmbiental(
        titulo: 'Extração Predatória',
        local: 'Bacia do Rio dos Macacos',
        distancia: '15km de você',
        nivel: 'Médio'),
    AlertaAmbiental(
        titulo: 'Desmatamento Recente',
        local: 'Sítio São Lourenço',
        distancia: '23km de você',
        nivel: 'Alto'),
  ];

  // Estado de Autenticação (Vazio = Deslogado)
  String _nomeUsuario = '';
  String _cidadeUsuario = '';

  final Map<String, Map<String, String>> _usuariosCadastrados = {
    'henzo@email.com': {
      'senha': '123456',
      'nome': 'Henzo Nery',
      'cidade': 'Tianguá - CE'
    }
  };

  @override
  void initState() {
    super.initState();
    _carregarDenunciasLocais();
  }

  Future<void> _salvarDenunciasLocais() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> mapaDenuncias =
        _minhasDenuncias.map((d) => d.toMap()).toList();
    final String jsonDados = json.encode(mapaDenuncias);
    await prefs.setString('salvamento_denuncias', jsonDados);
  }

  Future<void> _carregarDenunciasLocais() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonDados = prefs.getString('salvamento_denuncias');

    if (jsonDados != null) {
      final List<dynamic> listaDecodificada = json.decode(jsonDados);
      setState(() {
        _minhasDenuncias =
            listaDecodificada.map((item) => Denuncia.fromMap(item)).toList();
      });
    } else {
      // Dados iniciais padrões do MVP caso o banco esteja limpo
      setState(() {
        _minhasDenuncias = [
          Denuncia(
              id: '1',
              tipo: 'Excesso de Lixo',
              localizacao: 'Rio Verde, Centro',
              descricao: 'Descarte irregular próximo ao rio.',
              status: 'Pendente',
              data: '01/06/2026'),
          Denuncia(
              id: '2',
              tipo: 'Desmatamento',
              localizacao: 'Sítio Amaro',
              descricao: 'Corte ilegal de árvores nativas.',
              status: 'Em Análise',
              data: '28/05/2026'),
          Denuncia(
              id: '3',
              tipo: 'Poluição de Nascentes',
              localizacao: 'Serra da Ibiapaba',
              descricao: 'Esgoto correndo a céu aberto.',
              status: 'Concluído',
              data: '15/05/2026'),
        ];
      });
      await _salvarDenunciasLocais();
    }
  }

  Future<void> _adicionarDenuncia(
      String tipo, String local, String desc) async {
    setState(() {
      _minhasDenuncias.insert(
        0,
        Denuncia(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          tipo: tipo,
          localizacao: local,
          descricao: desc,
          status: 'Pendente',
          data: '13/06/2026',
        ),
      );
    });
    await _salvarDenunciasLocais();
  }

  void _atualizarPerfil(String novoNome, String novaCidade) {
    setState(() {
      _nomeUsuario = novoNome;
      _cidadeUsuario = novaCidade;
    });
  }

  // Ação reativa de LogOut sem quebrar ou clonar rotas de Navigator
  void _deslogarUsuario() {
    setState(() {
      _nomeUsuario = '';
      _cidadeUsuario = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    // Escolha dinâmica de tela dependendo do estado do login
    Widget telaInicial;

    if (_nomeUsuario.isEmpty) {
      telaInicial = AuthScreen(
        usuariosCadastrados: _usuariosCadastrados,
        onLoginSuccess: (nome, cidade) {
          setState(() {
            _nomeUsuario = nome;
            _cidadeUsuario = cidade;
          });
        },
        minhasDenuncias: _minhasDenuncias,
        alertasPublicos: _alertasPublicos,
        onAdicionarDenuncia: _adicionarDenuncia,
        nomeUsuario: _nomeUsuario,
        cidadeUsuario: _cidadeUsuario,
        onAtualizarPerfil: _atualizarPerfil,
        onLogoutSystem: _deslogarUsuario,
      );
    } else {
      telaInicial = NavigationShell(
        minhasDenuncias: _minhasDenuncias,
        alertasPublicos: _alertasPublicos,
        onAdicionarDenuncia: _adicionarDenuncia,
        nomeUsuario: _nomeUsuario,
        cidadeUsuario: _cidadeUsuario,
        onAtualizarPerfil: _atualizarPerfil,
        onLogoutAction: _deslogarUsuario,
      );
    }

    return MaterialApp(
      title: 'EcoSentinel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D1310),
        primaryColor: const Color(0xFF00E676),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E676),
          secondary: Color(0xFF05C46B),
          surface: Color(0xFF15201A),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1A2620),
          labelStyle: const TextStyle(color: Colors.white70),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: const BorderSide(color: Colors.white10)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide:
                  const BorderSide(color: Color(0xFF00E676), width: 1.5)),
        ),
      ),
      home: telaInicial,
    );
  }
}

// ==========================================
// TELA DE AUTENTICAÇÃO NATIVA
// ==========================================
class AuthScreen extends StatefulWidget {
  final Map<String, Map<String, String>> usuariosCadastrados;
  final Function(String, String) onLoginSuccess;
  final List<Denuncia> minhasDenuncias;
  final List<AlertaAmbiental> alertasPublicos;
  final Function(String, String, String) onAdicionarDenuncia;
  final String nomeUsuario;
  final String cidadeUsuario;
  final Function(String, String) onAtualizarPerfil;
  final VoidCallback onLogoutSystem;

  const AuthScreen({
    super.key,
    required this.usuariosCadastrados,
    required this.onLoginSuccess,
    required this.minhasDenuncias,
    required this.alertasPublicos,
    required this.onAdicionarDenuncia,
    required this.nomeUsuario,
    required this.cidadeUsuario,
    required this.onAtualizarPerfil,
    required this.onLogoutSystem,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String _currentForm = 'login';
  final _formLoginKey = GlobalKey<FormState>();
  final _formCadastroKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();

  final _nomeController = TextEditingController();
  final _emailCadastroController = TextEditingController();
  final _cpfController = TextEditingController();
  final _senhaCadastroController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  bool _isEmailValido(String email) {
    return RegExp(
            r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+")
        .hasMatch(email);
  }

  void _login() {
    if (!_formLoginKey.currentState!.validate()) return;

    String email = _emailController.text.trim().toLowerCase();
    String senha = _senhaController.text;

    if (widget.usuariosCadastrados.containsKey(email) &&
        widget.usuariosCadastrados[email]!['senha'] == senha) {
      String nome = widget.usuariosCadastrados[email]!['nome']!;
      String city = widget.usuariosCadastrados[email]!['cidade']!;
      widget.onLoginSuccess(nome, city);
    } else {
      _mostrarErro('Usuário não encontrado ou senha incorreta!');
    }
  }

  void _cadastrar() {
    if (!_formCadastroKey.currentState!.validate()) return;

    String nome = _nomeController.text.trim();
    String email = _emailCadastroController.text.trim().toLowerCase();
    String senha = _senhaCadastroController.text;

    if (widget.usuariosCadastrados.containsKey(email)) {
      _mostrarErro('E-mail já cadastrado!');
      return;
    }

    widget.usuariosCadastrados[email] = {
      'senha': senha,
      'nome': nome,
      'cidade': 'Tianguá - CE',
    };

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Conta criada! Faça login.'),
        backgroundColor: Colors.green));

    setState(() {
      _emailController.text = email;
      _currentForm = 'login';
    });
  }

  void _mostrarErro(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: _currentForm == 'cadastro'
                ? _buildCadastroForm()
                : _buildLoginForm(),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _formLoginKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.eco, size: 72, color: Color(0xFF00E676)),
          const Text('EcoSentinel',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E676))),
          const SizedBox(height: 48),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
                labelText: 'E-mail', prefixIcon: Icon(Icons.email_outlined)),
            validator: (v) => v == null || !_isEmailValido(v.trim())
                ? 'Insira um e-mail válido'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _senhaController,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Senha', prefixIcon: Icon(Icons.lock_outline)),
            validator: (v) =>
                v == null || v.isEmpty ? 'Digite sua senha' : null,
          ),
          const SizedBox(height: 24),
          _buildButton('Logar', _login),
          const SizedBox(height: 16),
          TextButton(
              onPressed: () => setState(() => _currentForm = 'cadastro'),
              child: const Text('Não tem uma conta? Cadastre-se',
                  style: TextStyle(color: Colors.white70))),
        ],
      ),
    );
  }

  Widget _buildCadastroForm() {
    return Form(
      key: _formCadastroKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.eco, size: 64, color: Color(0xFF00E676)),
          const Text('Criar Conta',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E676))),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nomeController,
            decoration: const InputDecoration(
                labelText: 'Nome completo',
                prefixIcon: Icon(Icons.person_outline)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Nome obrigatório';
              }
              // Adicione esta condição para bloquear menos de 3 letras:
              if (v.trim().length < 5) {
                return 'O nome deve ter pelo menos 5 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailCadastroController,
            decoration: const InputDecoration(
                labelText: 'E-mail', prefixIcon: Icon(Icons.email_outlined)),
            validator: (v) => v == null || !_isEmailValido(v.trim())
                ? 'E-mail inválido'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _cpfController,
            decoration: const InputDecoration(
                labelText: 'CPF', prefixIcon: Icon(Icons.badge_outlined)),
            validator: (v) => v == null || v.trim().length != 11
                ? 'CPF deve ter 11 dígitos'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _senhaCadastroController,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Senha', prefixIcon: Icon(Icons.lock_outline)),
            validator: (v) =>
                v == null || v.length < 6 ? 'Mínimo de 6 caracteres' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmarSenhaController,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Repita sua senha',
                prefixIcon: Icon(Icons.lock_outline)),
            validator: (v) => v != _senhaCadastroController.text
                ? 'As senhas não batem'
                : null,
          ),
          const SizedBox(height: 24),
          _buildButton('Cadastrar', _cadastrar),
          TextButton(
              onPressed: () => setState(() => _currentForm = 'login'),
              child: const Text('Já tem uma conta? Logar',
                  style: TextStyle(color: Colors.white70))),
        ],
      ),
    );
  }

  Widget _buildButton(String label, VoidCallback onPressed) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF05C46B),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30))),
        onPressed: onPressed,
        child: Text(label,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
      ),
    );
  }
}

// ==========================================
// SHELL DE NAVEGAÇÃO PRINCIPAL (4 ABAS)
// ==========================================
class NavigationShell extends StatefulWidget {
  final List<Denuncia> minhasDenuncias;
  final List<AlertaAmbiental> alertasPublicos;
  final Function(String, String, String) onAdicionarDenuncia;
  final String nomeUsuario;
  final String cidadeUsuario;
  final Function(String, String) onAtualizarPerfil;
  final VoidCallback onLogoutAction;

  const NavigationShell({
    super.key,
    required this.minhasDenuncias,
    required this.alertasPublicos,
    required this.onAdicionarDenuncia,
    required this.nomeUsuario,
    required this.cidadeUsuario,
    required this.onAtualizarPerfil,
    required this.onLogoutAction,
  });

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> telas = [
      DashboardView(
        minhasDenuncias: widget.minhasDenuncias,
        onAdicionarDenuncia: widget.onAdicionarDenuncia,
        nomeUsuario: widget.nomeUsuario,
        cidadeUsuario: widget.cidadeUsuario,
        onAtualizarPerfil: widget.onAtualizarPerfil,
        onLogoutCall: widget.onLogoutAction,
      ),
      const MapExplorerView(),
      MinhasDenunciasView(denuncias: widget.minhasDenuncias),
      PainelPublicoView(alertas: widget.alertasPublicos),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: telas),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF111A15),
        selectedItemColor: const Color(0xFF00E676),
        unselectedItemColor: Colors.white38,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_filled), label: 'Início'),
          BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined), label: 'Mapa'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined), label: 'Denúncias'),
          BottomNavigationBarItem(icon: Icon(Icons.public), label: 'Painel'),
        ],
      ),
    );
  }
}

// ==========================================
// ABA 1: DASHBOARD
// ==========================================
class DashboardView extends StatelessWidget {
  final List<Denuncia> minhasDenuncias;
  final Function(String, String, String) onAdicionarDenuncia;
  final String nomeUsuario;
  final String cidadeUsuario;
  final Function(String, String) onAtualizarPerfil;
  final VoidCallback onLogoutCall;

  const DashboardView({
    super.key,
    required this.minhasDenuncias,
    required this.onAdicionarDenuncia,
    required this.nomeUsuario,
    required this.cidadeUsuario,
    required this.onAtualizarPerfil,
    required this.onLogoutCall,
  });

  @override
  Widget build(BuildContext context) {
    int pendentes = minhasDenuncias.where((d) => d.status == 'Pendente').length;
    int concluidas =
        minhasDenuncias.where((d) => d.status == 'Concluído').length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const CircleAvatar(
                backgroundColor: Color(0xFF05C46B),
                child: Icon(Icons.person, color: Colors.white)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nomeUsuario,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(cidadeUsuario,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.white38)),
              ],
            )
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PerfilScreen(
                  nomeUsuario: nomeUsuario,
                  cidadeUsuario: cidadeUsuario,
                  onAtualizar: onAtualizarPerfil,
                  onLogout: onLogoutCall,
                ),
              ),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: const Color(0xFF15201A),
                  borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Icons.eco, color: Color(0xFF00E676), size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(
                          'Olá, $nomeUsuario! Seu engajamento ajuda de forma inteligente a proteger o ecossistema regional.',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white70))),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statItem(minhasDenuncias.length.toString(), 'Enviadas'),
                _statItem(concluidas.toString(), 'Resolvidas'),
                _statItem(pendentes.toString(), 'Pendentes'),
              ],
            ),
            const SizedBox(height: 24),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.3,
              children: [
                _actionCard(Icons.add_a_photo_outlined, 'Nova Denúncia', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => NovaDenunciaScreen(
                              onAdicionar: onAdicionarDenuncia)));
                }),
                _actionCard(Icons.map_outlined, 'Mapa Interativo', () {
                  final shell =
                      context.findAncestorStateOfType<_NavigationShellState>();
                  if (shell != null)
                    shell.setState(() => shell._currentIndex = 1);
                }),
                _actionCard(Icons.folder_open_outlined, 'Histórico', () {
                  final shell =
                      context.findAncestorStateOfType<_NavigationShellState>();
                  if (shell != null)
                    shell.setState(() => shell._currentIndex = 2);
                }),
                _actionCard(Icons.exit_to_app, 'Sair / Deslogar', onLogoutCall),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E676))),
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.white54)),
      ],
    );
  }

  Widget _actionCard(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
            color: const Color(0xFF15201A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1))),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: const Color(0xFF00E676)),
            const SizedBox(height: 10),
            Text(label,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// ABA 2: MAPA INTERATIVO SIMULADO
// ==========================================
class MapExplorerView extends StatelessWidget {
  const MapExplorerView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Mapa Ambiental de Tianguá'),
          backgroundColor: Colors.transparent,
          elevation: 0),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Pesquisar bairros ou focos...',
                prefixIcon: const Icon(Icons.search),
                fillColor: const Color(0xFF111A15),
                filled: true,
              ),
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2620),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Opacity(
                      opacity: 0.05,
                      child: Icon(Icons.grid_4x4,
                          size: MediaQuery.of(context).size.width * 0.8,
                          color: Colors.white),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.map_outlined,
                            size: 64, color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 8),
                        Text('Região Central de Tianguá',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 14)),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 100,
                    left: 80,
                    child: _buildInteractiveMarker(
                      context,
                      icon: Icons.local_fire_department,
                      color: Colors.redAccent,
                      label: 'Queimada Ativa',
                      detalhes:
                          'Foco de incêndio florestal de médias proporções em andamento próximo à Fazenda Rio Verde.',
                    ),
                  ),
                  Positioned(
                    bottom: 150,
                    right: 70,
                    child: _buildInteractiveMarker(
                      context,
                      icon: Icons.delete_outline,
                      color: Colors.orangeAccent,
                      label: 'Lixo Acumulado',
                      detalhes:
                          'Descarte clandestino e ilegal de resíduos sólidos e entulhos perto do leito do rio central.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveMarker(BuildContext context,
      {required IconData icon,
      required Color color,
      required String label,
      required String detalhes}) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF15201A),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            content:
                Text(detalhes, style: const TextStyle(color: Colors.white70)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Entendido',
                      style: TextStyle(color: Color(0xFF00E676))))
            ],
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1310),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// ABA 3: HISTÓRICO DE DENÚNCIAS
// ==========================================
class MinhasDenunciasView extends StatelessWidget {
  final List<Denuncia> denuncias;
  const MinhasDenunciasView({super.key, required this.denuncias});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Minhas Ocorrências'),
          backgroundColor: Colors.transparent,
          elevation: 0),
      body: denuncias.isEmpty
          ? const Center(child: Text('Nenhuma denúncia criada até o momento.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: denuncias.length,
              itemBuilder: (context, i) => Card(
                color: const Color(0xFF15201A),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  title: Text(denuncias[i].tipo,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(denuncias[i].localizacao),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(denuncias[i].status,
                        style: const TextStyle(
                            color: Color(0xFF00E676), fontSize: 12)),
                  ),
                ),
              ),
            ),
    );
  }
}

// ==========================================
// ABA 4: PAINEL PÚBLICO
// ==========================================
class PainelPublicoView extends StatelessWidget {
  final List<AlertaAmbiental> alertas;
  const PainelPublicoView({super.key, required this.alertas});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Alertas Públicos'),
          backgroundColor: Colors.transparent,
          elevation: 0),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: alertas.length,
        itemBuilder: (context, i) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0xFF15201A),
              borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: alertas[i].nivel == 'Alto'
                      ? Colors.redAccent
                      : Colors.orange,
                  size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alertas[i].titulo,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${alertas[i].local} • ${alertas[i].distancia}',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              Chip(
                backgroundColor: const Color(0xFF1A2620),
                label: Text(alertas[i].nivel,
                    style: TextStyle(
                        color: alertas[i].nivel == 'Alto'
                            ? Colors.redAccent
                            : Colors.orange)),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// FORMULÁRIO DE NOVA DENÚNCIA
// ==========================================
class NovaDenunciaScreen extends StatefulWidget {
  final Function(String, String, String) onAdicionar;
  const NovaDenunciaScreen({super.key, required this.onAdicionar});

  @override
  State<NovaDenunciaScreen> createState() => _NovaDenunciaScreenState();
}

class _NovaDenunciaScreenState extends State<NovaDenunciaScreen> {
  final _formDenunciaKey = GlobalKey<FormState>();
  final _localController = TextEditingController();
  final _descController = TextEditingController();
  String? _tipoSelecionado = 'Excesso de Lixo';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Nova Ocorrência'),
          backgroundColor: Colors.transparent,
          elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formDenunciaKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: _tipoSelecionado,
                decoration:
                    const InputDecoration(labelText: 'Tipo de Problema'),
                items: [
                  'Excesso de Lixo',
                  'Desmatamento',
                  'Poluição de Nascentes'
                ]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => _tipoSelecionado = v,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _localController,
                decoration: const InputDecoration(
                    labelText: 'Localização / Referência'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Informe o local' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Descrição Detalhada'),
                validator: (v) => v == null || v.trim().length < 10
                    ? 'A descrição deve ter au menos 10 letras'
                    : null,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF05C46B),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30))),
                  onPressed: () {
                    if (_formDenunciaKey.currentState!.validate()) {
                      widget.onAdicionar(
                          _tipoSelecionado!,
                          _localController.text.trim(),
                          _descController.text.trim());
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Enviar Denúncia',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// TELA DE PERFIL
// ==========================================
class PerfilScreen extends StatefulWidget {
  final String nomeUsuario;
  final String cidadeUsuario;
  final Function(String, String) onAtualizar;
  final VoidCallback onLogout;

  const PerfilScreen(
      {super.key,
      required this.nomeUsuario,
      required this.cidadeUsuario,
      required this.onAtualizar,
      required this.onLogout});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _formPerfilKey = GlobalKey<FormState>();
  late TextEditingController _nomeController;
  late TextEditingController _cidadeController;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.nomeUsuario);
    _cidadeController = TextEditingController(text: widget.cidadeUsuario);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Editar Perfil'),
          backgroundColor: Colors.transparent),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formPerfilKey,
          child: Column(
            children: [
              const CircleAvatar(
                  radius: 40,
                  backgroundColor: Color(0xFF00E676),
                  child: Icon(Icons.person, size: 40, color: Colors.white)),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Nome não pode ser vazio'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cidadeController,
                decoration: const InputDecoration(labelText: 'Cidade'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Cidade não pode ser vazia'
                    : null,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF05C46B),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30))),
                  onPressed: () {
                    if (_formPerfilKey.currentState!.validate()) {
                      widget.onAtualizar(_nomeController.text.trim(),
                          _cidadeController.text.trim());
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Salvar Alterações',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                onPressed: () {
                  Navigator.pop(context); // Fecha a tela de Perfil primeiro
                  widget.onLogout(); // Executa a limpeza da sessão
                },
                icon: const Icon(Icons.logout),
                label: const Text('Desconectar Conta',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }
}
