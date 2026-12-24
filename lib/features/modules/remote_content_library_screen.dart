import 'package:flutter/material.dart';
import '../../core/services/backend_api.dart';
import 'pdf_reader_screen.dart';

class RemoteContentLibraryScreen extends StatefulWidget {
  const RemoteContentLibraryScreen({super.key});
  @override
  State<RemoteContentLibraryScreen> createState() => _RemoteContentLibraryScreenState();
}

class _RemoteContentLibraryScreenState extends State<RemoteContentLibraryScreen> {
  late Future<List<Map<String, dynamic>>> _items = BackendApi.instance.publishedContent();
  final Set<String> _downloading = {};
  Future<void> _refresh() async => setState(() { _items = BackendApi.instance.publishedContent(); });
  Future<void> _open(Map<String, dynamic> item) async {
    final id = item['id'] as String;
    setState(() => _downloading.add(id));
    try {
      final file = await BackendApi.instance.downloadPublishedContent(item);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PdfReaderScreen(title: item['title'] as String? ?? 'Study material', localFilePath: file.path)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to load this material. Check your connection and try again.')));
    } finally { if (mounted) setState(() => _downloading.remove(id)); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Online materials'), actions: [IconButton(onPressed: _refresh, tooltip: 'Refresh', icon: const Icon(Icons.refresh))]),
    body: RefreshIndicator(onRefresh: _refresh, child: FutureBuilder<List<Map<String, dynamic>>>(future: _items, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return ListView(children: const [SizedBox(height: 120), Center(child: Text('Online materials could not be loaded. Pull to refresh.'))]);
      final items = snapshot.data ?? const [];
      if (items.isEmpty) return ListView(children: const [SizedBox(height: 120), Center(child: Text('No online PDF materials are available yet.'))]);
      return ListView.builder(padding: const EdgeInsets.all(16), itemCount: items.length, itemBuilder: (context, index) {
        final item = items[index]; final id = item['id'] as String; final downloading = _downloading.contains(id);
        return Card(child: ListTile(leading: Icon(item['is_free_preview'] == true ? Icons.menu_book : Icons.lock_open), title: Text(item['title'] as String? ?? 'Study material'), subtitle: Text('${item['subject'] ?? ''} · ${item['university'] ?? 'Shared'} · ${item['is_free_preview'] == true ? 'Free preview' : 'Premium'}'), trailing: downloading ? const SizedBox(width: 24,height: 24,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download), onTap: downloading ? null : () => _open(item)));
      });
    })),
  );
}
