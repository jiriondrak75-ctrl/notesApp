import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

// VS Code-inspired dark palette
const _bg = Color(0xFF28282B);       // dark grey — background
const _surface = Color(0xFF111111);  // near-black — header & cards
const _surfaceVariant = Color(0xFF1E1E1E);
const _blue = Color(0xFF0E639C);
const _blueLight = Color(0xFF1177BB);
const _text = Color(0xFFD4D4D4);
const _textDim = Color(0xFF858585);

void main() {
  runApp(const NotesApp());
}

class Note {
  final String id;
  String text;
  DateTime createdAt;

  Note({required this.id, required this.text, required this.createdAt});

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'],
        text: json['text'],
        createdAt: DateTime.parse(json['createdAt']),
      );
}

class _DeletedNote {
  final String id;
  _DeletedNote(this.id);
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(
          surface: _surface,
          surfaceContainerHighest: _surfaceVariant,
          primary: _blue,
          onPrimary: Colors.white,
          secondary: _blueLight,
          onSecondary: Colors.white,
          secondaryContainer: _surfaceVariant,
          onSecondaryContainer: _text,
          onSurface: _text,
          outline: _textDim,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _surface,
          foregroundColor: _text,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        dividerColor: _surfaceVariant,
        listTileTheme: const ListTileThemeData(
          textColor: _text,
          iconColor: _textDim,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: _text),
          bodySmall: TextStyle(color: _textDim),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _blue,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          hintStyle: TextStyle(color: _textDim),
        ),
      ),
      home: const NotesListPage(),
    );
  }
}

class NotesListPage extends StatefulWidget {
  const NotesListPage({super.key});

  @override
  State<NotesListPage> createState() => _NotesListPageState();
}

class _NotesListPageState extends State<NotesListPage> {
  List<Note> _notes = [];

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('notes') ?? [];
    setState(() {
      _notes = raw
          .map((s) => Note.fromJson(jsonDecode(s)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'notes', _notes.map((n) => jsonEncode(n.toJson())).toList());
  }

  void _deleteNote(String id) {
    setState(() {
      _notes.removeWhere((n) => n.id == id);
    });
    _saveNotes();
  }

  Future<void> _openNote(Note? note) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditPage(note: note)),
    );
    if (result is _DeletedNote) {
      setState(() => _notes.removeWhere((n) => n.id == result.id));
      _saveNotes();
    } else if (result is Note) {
      setState(() {
        final index = _notes.indexWhere((n) => n.id == result.id);
        if (index >= 0) {
          _notes[index] = result;
        } else {
          _notes.add(result);
        }
        _notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
      _saveNotes();
    }
  }

  String _preview(String text) {
    final trimmed = text.trim().replaceAll('\n', ' ');
    return trimmed.length > 60 ? '${trimmed.substring(0, 60)}…' : trimmed;
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Today ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }

  void _confirmDelete(Note note) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete note?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteNote(note.id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        backgroundColor: _surface,
      ),
      body: _notes.isEmpty
          ? const Center(child: Text('No notes yet. Tap + to add one.'))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _notes.length,
              itemBuilder: (context, index) {
                final note = _notes[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openNote(note),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _preview(note.text),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: _text, fontSize: 15),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDate(note.createdAt),
                                    style: const TextStyle(
                                        color: _textDim, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              color: Colors.white,
                              onPressed: () => _confirmDelete(note),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openNote(null),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class NoteEditPage extends StatefulWidget {
  final Note? note;
  const NoteEditPage({super.key, this.note});

  @override
  State<NoteEditPage> createState() => _NoteEditPageState();
}

class _NoteEditPageState extends State<NoteEditPage> {
  late TextEditingController _controller;
  final SpeechToText _speech = SpeechToText();
  bool _speechAvailable = false;
  bool _listening = false;
  // Text that existed before the current speech session started
  String _textBeforeSpeech = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.note?.text ?? '');
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final available = await _speech.initialize();
    if (mounted) setState(() => _speechAvailable = available);
  }

  @override
  void dispose() {
    _speech.stop();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }

    _textBeforeSpeech = _controller.text;
    // Place cursor at end so appended text feels natural
    setState(() => _listening = true);

    await _speech.listen(
      onResult: (result) {
        final recognized = result.recognizedWords;
        final base = _textBeforeSpeech;
        final separator = base.isNotEmpty && !base.endsWith(' ') ? ' ' : '';
        // On final result append a newline so next speech starts on a new line
        final suffix = result.finalResult ? '\n' : '';
        final newText = '$base$separator$recognized$suffix';
        _controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
        // Update base so subsequent partial results for the same session are correct
        if (result.finalResult) {
          _textBeforeSpeech = newText;
        }
      },
      listenFor: const Duration(minutes: 5),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
    );

    // Called when speech ends naturally (silence / pauseFor reached)
    _speech.statusListener = (status) {
      if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
        if (mounted) setState(() => _listening = false);
      }
    };
  }

  void _delete() {
    Navigator.pop(context, _DeletedNote(widget.note!.id));
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final note = Note(
      id: widget.note?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      createdAt: widget.note?.createdAt ?? DateTime.now(),
    );
    Navigator.pop(context, note);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'New Note' : 'Edit Note'),
        backgroundColor: _surface,
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _controller,
                autofocus: true,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'Write your note here…',
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          _BottomBar(
            listening: _listening,
            speechAvailable: _speechAvailable,
            onMicTap: _toggleListening,
            onSave: _save,
            onDelete: widget.note != null ? _delete : null,
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final bool listening;
  final bool speechAvailable;
  final VoidCallback onMicTap;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

  const _BottomBar({
    required this.listening,
    required this.speechAvailable,
    required this.onMicTap,
    required this.onSave,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        color: _bg,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Row(
          children: [
            // Delete — left
            if (onDelete != null)
              FloatingActionButton(
                heroTag: 'delete',
                onPressed: onDelete,
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                tooltip: 'Delete note',
                child: const Icon(Icons.delete_outline),
              ),
            // Mic — center
            if (speechAvailable) ...[
              const Spacer(),
              if (listening)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text('Listening…',
                      style: TextStyle(color: color.primary, fontWeight: FontWeight.w500)),
                ),
              FloatingActionButton(
                heroTag: 'mic',
                onPressed: onMicTap,
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                tooltip: listening ? 'Stop dictation' : 'Start dictation',
                child: Icon(listening ? Icons.mic : Icons.mic_none),
              ),
              const Spacer(),
            ] else
              const Spacer(),
            // Save — right
            FloatingActionButton(
              heroTag: 'save',
              onPressed: onSave,
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              tooltip: 'Save',
              child: const Icon(Icons.check),
            ),
          ],
        ),
      ),
    );
  }
}
