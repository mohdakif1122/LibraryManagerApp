import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  runApp(LibraryApp(isDarkMode: isDarkMode));
}

class LibraryApp extends StatefulWidget {
  final bool isDarkMode;
  const LibraryApp({super.key, required this.isDarkMode});

  @override
  State<LibraryApp> createState() => _LibraryAppState();
}

class _LibraryAppState extends State<LibraryApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.isDarkMode;
  }

  void _toggleTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    setState(() => _isDarkMode = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Library Manager',
      debugShowCheckedModeBanner: false,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: SplashScreen(
        onThemeToggle: _toggleTheme,
        isDarkMode: _isDarkMode,
      ),
    );
  }
}

/// ─────────────────────────────────────────────
/// 🌟 SPLASH SCREEN
/// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  final void Function(bool) onThemeToggle;
  final bool isDarkMode;
  const SplashScreen({super.key, required this.onThemeToggle, required this.isDarkMode});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _opacity = 0.0;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() => _opacity = 1.0);
    });
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RoleSelectionScreen(
            onThemeToggle: widget.onThemeToggle,
            isDarkMode: widget.isDarkMode,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo,
      body: Center(
        child: AnimatedOpacity(
          opacity: _opacity,
          duration: const Duration(seconds: 1),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.local_library, size: 120, color: Colors.white),
              SizedBox(height: 20),
              Text(
                "Library Manager",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────
/// ROLE SELECTION SCREEN
/// ─────────────────────────────────────────────
class RoleSelectionScreen extends StatelessWidget {
  final void Function(bool) onThemeToggle;
  final bool isDarkMode;
  const RoleSelectionScreen({super.key, required this.onThemeToggle, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo[50],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_library, size: 100, color: Colors.indigo),
              const SizedBox(height: 20),
              const Text(
                'Library Manager',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Login as Admin'),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HomeScreen(
                        isAdmin: true,
                        onThemeToggle: onThemeToggle,
                        isDarkMode: isDarkMode,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.indigo,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Colors.indigo),
                ),
                icon: const Icon(Icons.person),
                label: const Text('Continue as User'),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HomeScreen(
                        isAdmin: false,
                        onThemeToggle: onThemeToggle,
                        isDarkMode: isDarkMode,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────
/// BOOK MODEL + DATABASE HELPER
/// ─────────────────────────────────────────────
class Book {
  final String id;
  final String title;
  final String author;
  final String year;

  Book({required this.id, required this.title, required this.author, required this.year});

  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'author': author, 'year': year};
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('library.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id TEXT PRIMARY KEY,
        title TEXT,
        author TEXT,
        year TEXT
      )
    ''');
  }

  Future<List<Book>> getBooks() async {
    final db = await instance.database;
    final result = await db.query('books');
    return result.map((json) => Book(
      id: json['id'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      year: json['year'] as String,
    )).toList();
  }

  Future<void> insertBook(Book book) async {
    final db = await instance.database;
    await db.insert('books', book.toMap());
  }

  Future<void> updateBook(Book book) async {
    final db = await instance.database;
    await db.update('books', book.toMap(), where: 'id = ?', whereArgs: [book.id]);
  }

  Future<void> deleteBook(String id) async {
    final db = await instance.database;
    await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }
}

/// ─────────────────────────────────────────────
/// HOME SCREEN
/// ─────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final bool isAdmin;
  final void Function(bool) onThemeToggle;
  final bool isDarkMode;
  const HomeScreen({
    super.key,
    required this.isAdmin,
    required this.onThemeToggle,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Book> _books = [];
  List<Book> _filteredBooks = [];
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final data = await _db.getBooks();
    setState(() {
      _books = data;
      _filteredBooks = data;
    });
  }

  void _filterBooks(String query) {
    final filtered = _books
        .where((b) =>
            b.title.toLowerCase().contains(query.toLowerCase()) ||
            b.author.toLowerCase().contains(query.toLowerCase()) ||
            b.year.contains(query))
        .toList();
    setState(() => _filteredBooks = filtered);
  }

  void _showBookDialog({Book? book}) {
    final titleController = TextEditingController(text: book?.title ?? '');
    final authorController = TextEditingController(text: book?.author ?? '');
    final yearController = TextEditingController(text: book?.year ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(book == null ? 'Add Book' : 'Edit Book'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: authorController, decoration: const InputDecoration(labelText: 'Author')),
            TextField(controller: yearController, decoration: const InputDecoration(labelText: 'Year')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            onPressed: () async {
              final id = book?.id ?? const Uuid().v4();
              final newBook = Book(
                id: id,
                title: titleController.text,
                author: authorController.text,
                year: yearController.text,
              );
              if (book == null) {
                await _db.insertBook(newBook);
              } else {
                await _db.updateBook(newBook);
              }
              if (mounted) Navigator.pop(context);
              _loadBooks();
            },
            child: Text(book == null ? 'Add' : 'Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBook(String id) async {
    await _db.deleteBook(id);
    _loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'Library Manager (Admin)' : 'Library Manager'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.dark_mode : Icons.light_mode),
            onPressed: () => widget.onThemeToggle(!widget.isDarkMode),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => RoleSelectionScreen(
                    onThemeToggle: widget.onThemeToggle,
                    isDarkMode: widget.isDarkMode,
                  ),
                ),
              );
            },
          )
        ],
      ),
      body: Column(
        children: [
          // 📊 Info Card
          Card(
            margin: const EdgeInsets.all(12),
            color: Colors.indigo.shade100,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('📚 Total Books: ${_books.length}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(widget.isAdmin ? '👩‍💼 Admin Mode' : '👤 User Mode', style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ),

          // 🔍 Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _searchController,
              onChanged: _filterBooks,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search by title, author, or year',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 📖 Book List
          Expanded(
            child: _filteredBooks.isEmpty
                ? const Center(child: Text('No books found.'))
                : ListView.builder(
                    itemCount: _filteredBooks.length,
                    itemBuilder: (context, index) {
                      final book = _filteredBooks[index];
                      return Slidable(
                        key: ValueKey(book.id),
                        enabled: widget.isAdmin,
                        endActionPane: widget.isAdmin
                            ? ActionPane(
                                motion: const DrawerMotion(),
                                children: [
                                  SlidableAction(
                                    onPressed: (_) => _showBookDialog(book: book),
                                    icon: Icons.edit,
                                    backgroundColor: Colors.amber,
                                  ),
                                  SlidableAction(
                                    onPressed: (_) => _deleteBook(book.id),
                                    icon: Icons.delete,
                                    backgroundColor: Colors.red,
                                  ),
                                ],
                              )
                            : null,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.indigo.shade100,
                            child: const Icon(Icons.menu_book, color: Colors.indigo),
                          ),
                          title: Text(book.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${book.author} (${book.year})'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              onPressed: () => _showBookDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
