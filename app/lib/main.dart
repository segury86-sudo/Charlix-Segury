import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'PEGA_AQUI_TU_URL';
const supabaseAnonKey = 'PEGA_AQUI_TU_ANON_KEY';

final bool configurado =
    !supabaseUrl.startsWith('PEGA') && !supabaseAnonKey.startsWith('PEGA');

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

SupabaseClient get sb => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (configurado) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const CharlixApp());
}

class CharlixApp extends StatelessWidget {
  const CharlixApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) => MaterialApp(
        title: 'Charlix Segury',
        debugShowCheckedModeBanner: false,
        themeMode: mode,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.teal,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: configurado ? const AuthGate() : const FaltaConfig(),
      ),
    );
  }
}

void aviso(BuildContext c, String t) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
}

String hora(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class FaltaConfig extends StatelessWidget {
  const FaltaConfig({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Falta configurar el servidor.\n\nPega tu URL y tu clave anon de Supabase al inicio de main.dart.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

// ---------- Sesión ----------

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: sb.auth.onAuthStateChange,
      builder: (_, snap) {
        final session = snap.data?.session ?? sb.auth.currentSession;
        return session == null ? const LoginPage() : const HomePage();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _registro = false;
  bool _cargando = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    final name = _name.text.trim();
    if (email.isEmpty || pass.length < 6 || (_registro && name.isEmpty)) {
      aviso(context, 'Completa los datos (contraseña de 6 caracteres o más)');
      return;
    }
    setState(() => _cargando = true);
    try {
      if (_registro) {
        final r = await sb.auth
            .signUp(email: email, password: pass, data: {'name': name});
        if (r.session == null && mounted) {
          aviso(context, 'Revisa tu correo para confirmar la cuenta');
        }
      } else {
        await sb.auth.signInWithPassword(email: email, password: pass);
      }
    } on AuthException catch (e) {
      if (mounted) aviso(context, e.message);
    } catch (_) {
      if (mounted) aviso(context, 'Error de conexión');
    }
    if (mounted) setState(() => _cargando = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.lock_outline, size: 80, color: cs.primary),
                const SizedBox(height: 12),
                const Text('Charlix Segury',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Mensajería privada y segura'),
                const SizedBox(height: 28),
                if (_registro) ...[
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                        labelText: 'Tu nombre', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'Correo', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Contraseña', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _cargando ? null : _enviar,
                    child: _cargando
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_registro ? 'Crear cuenta' : 'Entrar'),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _registro = !_registro),
                  child: Text(_registro
                      ? 'Ya tengo cuenta'
                      : '¿No tienes cuenta? Regístrate'),
                ),
                const SizedBox(height: 24),
                const Text('Creado por José Pedro Farias Ibarra',
                    style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Inicio ----------

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: const [ChatsTab(), AjustesTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.chat_outlined),
              selectedIcon: Icon(Icons.chat),
              label: 'Chats'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Ajustes'),
        ],
      ),
    );
  }
}

// ---------- Lista de chats ----------

class ChatItem {
  final String convId;
  final String otherName;
  final String? lastText;
  final DateTime? lastTime;
  final int unread;
  ChatItem(this.convId, this.otherName, this.lastText, this.lastTime, this.unread);
}

Future<String> conversacionCon(String other) async {
  final me = sb.auth.currentUser!.id;
  final ex = await sb
      .from('conversations')
      .select('id')
      .or('and(user_a.eq.$me,user_b.eq.$other),and(user_a.eq.$other,user_b.eq.$me)')
      .maybeSingle();
  if (ex != null) return ex['id'] as String;
  final nuevo = await sb
      .from('conversations')
      .insert({'user_a': me, 'user_b': other})
      .select('id')
      .single();
  return nuevo['id'] as String;
}

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  List<ChatItem> _items = [];
  bool _cargando = true;
  String _q = '';
  RealtimeChannel? _canal;

  @override
  void initState() {
    super.initState();
    _cargar();
    _canal = sb
        .channel('lista-chats')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) => _cargar(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    if (_canal != null) sb.removeChannel(_canal!);
    super.dispose();
  }

  Future<void> _cargar() async {
    final user = sb.auth.currentUser;
    if (user == null) return;
    final me = user.id;
    try {
      final convs =
          await sb.from('conversations').select().or('user_a.eq.$me,user_b.eq.$me');
      final items = <ChatItem>[];
      for (final c in convs) {
        final otherId = (c['user_a'] == me ? c['user_b'] : c['user_a']) as String;
        final id = c['id'] as String;
        final p = await sb.from('profiles').select('name').eq('id', otherId).maybeSingle();
        final ult = await sb
            .from('messages')
            .select()
            .eq('conversation_id', id)
            .order('created_at', ascending: false)
            .limit(1);
        final sinLeer = await sb
            .from('messages')
            .select('id')
            .eq('conversation_id', id)
            .neq('sender', me)
            .eq('read', false);
        items.add(ChatItem(
          id,
          (p?['name'] as String?) ?? 'Usuario',
          ult.isEmpty ? null : ult.first['body'] as String,
          ult.isEmpty
              ? null
              : DateTime.parse(ult.first['created_at'] as String).toLocal(),
          sinLeer.length,
        ));
      }
      items.sort((a, b) => (b.lastTime ?? DateTime(2000))
          .compareTo(a.lastTime ?? DateTime(2000)));
      if (mounted) {
        setState(() {
          _items = items;
          _cargando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = _items
        .where((c) => c.otherName.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Charlix Segury')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
              context, MaterialPageRoute(builder: (_) => const UsuariosPage()));
          _cargar();
        },
        child: const Icon(Icons.chat),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Buscar',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _cargar,
                    child: lista.isEmpty
                        ? ListView(children: const [
                            SizedBox(height: 120),
                            Center(
                                child: Text(
                                    'Sin chats todavía.\nToca el botón para empezar uno.',
                                    textAlign: TextAlign.center)),
                          ])
                        : ListView.builder(
                            itemCount: lista.length,
                            itemBuilder: (_, i) {
                              final c = lista[i];
                              return ListTile(
                                leading: const CircleAvatar(child: Icon(Icons.person)),
                                title: Text(c.otherName),
                                subtitle: Text(c.lastText ?? 'Sin mensajes',
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (c.lastTime != null)
                                      Text(hora(c.lastTime!),
                                          style: const TextStyle(fontSize: 12)),
                                    if (c.unread > 0)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.primary,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text('${c.unread}',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary)),
                                      ),
                                  ],
                                ),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => ChatPage(
                                            convId: c.convId, title: c.otherName)),
                                  );
                                  _cargar();
                                },
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------- Elegir usuario para chatear ----------

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});
  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  List<Map<String, dynamic>> _users = [];
  bool _cargando = true;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final me = sb.auth.currentUser!.id;
      final r = await sb
          .from('profiles')
          .select('id, name, email')
          .neq('id', me)
          .order('name')
          .limit(200);
      if (mounted) setState(() => _users = List<Map<String, dynamic>>.from(r));
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo cargar la lista');
    }
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _abrir(Map<String, dynamic> u) async {
    try {
      final id = await conversacionCon(u['id'] as String);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => ChatPage(convId: id, title: u['name'] as String)),
      );
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo abrir el chat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = _users.where((u) {
      final t = '${u['name']} ${u['email']}'.toLowerCase();
      return t.contains(_q.toLowerCase());
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo chat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o correo',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : lista.isEmpty
                    ? const Center(child: Text('No hay otros usuarios todavía'))
                    : ListView.builder(
                        itemCount: lista.length,
                        itemBuilder: (_, i) {
                          final u = lista[i];
                          return ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person)),
                            title: Text(u['name'] as String),
                            subtitle: Text((u['email'] as String?) ?? ''),
                            onTap: () => _abrir(u),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ---------- Conversación ----------

class ChatPage extends StatefulWidget {
  final String convId;
  final String title;
  const ChatPage({super.key, required this.convId, required this.title});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _c = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _stream;
  bool _marcando = false;

  String get me => sb.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _stream = sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.convId)
        .order('created_at', ascending: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _marcarLeidos() async {
    if (_marcando) return;
    _marcando = true;
    try {
      await sb
          .from('messages')
          .update({'read': true})
          .eq('conversation_id', widget.convId)
          .neq('sender', me)
          .eq('read', false);
    } catch (_) {}
    _marcando = false;
  }

  Future<void> _enviar() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    try {
      await sb.from('messages').insert(
          {'conversation_id': widget.convId, 'sender': me, 'body': t});
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo enviar el mensaje');
    }
  }

  void _opciones(Map<String, dynamic> m) {
    final mio = m['sender'] == me;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copiar'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: m['body'] as String));
                Navigator.pop(ctx);
              },
            ),
            if (mio)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Eliminar'),
                onTap: () async {
                  Navigator.pop(ctx);
 
