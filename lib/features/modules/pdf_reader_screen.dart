import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/widgets/theme_toggle.dart';

class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({
    required this.title,
    this.assetPath = '',
    this.localFilePath,
    this.showDownload = true,
    this.allowTextSelection = false,
    super.key,
  });

  final String title;
  final String assetPath;
  final String? localFilePath;
  final bool showDownload;
  final bool allowTextSelection;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  static const _downloadChannel = MethodChannel(
    'com.example.eduethiopia/download',
  );

  String? _filePath;
  bool _downloading = false;
  bool _preparing = true;
  final PdfViewerController _pdfViewerController = PdfViewerController();
  double? _fitScale;
  int _zoomPercent = 100;

  @override
  void initState() {
    super.initState();
    _preparePdf();
  }

  Future<void> _preparePdf() async {
    try {
      if (widget.localFilePath != null && await File(widget.localFilePath!).exists()) {
        if (!mounted) return;
        setState(() { _filePath = widget.localFilePath; _preparing = false; });
        return;
      }
      final data = await rootBundle.load(widget.assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final directory = Platform.isAndroid
          ? await getApplicationCacheDirectory()
          : await getApplicationSupportDirectory();
      final fileName =
          '${widget.title.replaceAll(RegExp(r'[<>:"/\\\\|?*]'), ' ').trim()}.pdf';
      final file = File('${directory.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() {
        _filePath = file.path;
        _preparing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _preparing = false);
    }
  }

  Future<void> _downloadPdf() async {
    if (_downloading) return;
    setState(() => _downloading = true);

    try {
      final bytes = widget.localFilePath != null
          ? await File(widget.localFilePath!).readAsBytes()
          : (await rootBundle.load(widget.assetPath)).buffer.asUint8List();
      final fileName =
          '${widget.title.replaceAll(RegExp(r'[<>:"/\\\\|?*]'), ' ').trim()}.pdf';

      if (Platform.isAndroid) {
        await _downloadChannel.invokeMethod<void>('savePdf', {
          'fileName': fileName,
          'bytes': bytes,
        });
      } else if (Platform.isIOS) {
        await _downloadChannel.invokeMethod<void>('savePdf', {
          'fileName': fileName,
          'bytes': bytes,
        });
      }

      if (!mounted) return;
      AppNotification.show(
        context,
        message: 'Downloaded to device',
        type: AppNotificationType.success,
      );
    } catch (_) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: 'Could not download this PDF',
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _onViewerReady(PdfDocument document, PdfViewerController controller) {
    if (!controller.isReady) return;
    final fitScale = controller.alternativeFitScale ?? controller.coverScale;
    if (!fitScale.isFinite || fitScale <= 0) return;
    final wasReady = _fitScale != null;
    _fitScale = fitScale;
    controller.removeListener(_syncZoomLabel);
    controller.addListener(_syncZoomLabel);
    _syncZoomLabel();
    if (!wasReady && mounted) setState(() {});
  }

  void _syncZoomLabel() {
    final fitScale = _fitScale;
    if (!mounted || fitScale == null || !_pdfViewerController.isReady) return;
    final percent = (_pdfViewerController.currentZoom / fitScale * 100)
        .round()
        .clamp(100, 800);
    if (percent == _zoomPercent) return;
    setState(() => _zoomPercent = percent);
  }

  Future<void> _changeZoom(bool zoomIn) async {
    final fitScale = _fitScale;
    if (fitScale == null || !_pdfViewerController.isReady) return;
    final currentPercent = (_pdfViewerController.currentZoom / fitScale * 100)
        .round();
    final targetPercent = (currentPercent * (zoomIn ? 1.25 : 0.8))
        .round()
        .clamp(100, 300);
    if (targetPercent == currentPercent) return;
    await _pdfViewerController.setZoom(
      _pdfViewerController.centerPosition,
      fitScale * targetPercent / 100,
    );
  }

  @override
  void dispose() {
    _pdfViewerController.removeListener(_syncZoomLabel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nativeSupported = Platform.isAndroid || Platform.isIOS;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          const ThemeToggle(),
          IconButton(
            tooltip: 'Zoom out',
            onPressed: _fitScale == null || _zoomPercent <= 100
                ? null
                : () => _changeZoom(false),
            icon: const Icon(Icons.zoom_out_rounded),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '$_zoomPercent%',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Zoom in',
            onPressed: _fitScale == null || _zoomPercent >= 300
                ? null
                : () => _changeZoom(true),
            icon: const Icon(Icons.zoom_in_rounded),
          ),
          if (widget.showDownload)
            IconButton(
              tooltip: 'Download PDF',
              onPressed: _downloading ? null : _downloadPdf,
              icon: _downloadingIcon,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          if (_preparing)
            const Center(child: CircularProgressIndicator())
          else if (!nativeSupported)
            const Center(
              child: Text('Native PDF reading is available on mobile devices'),
            )
          else if (_filePath == null)
            const Center(child: Text('Could not prepare this PDF'))
          else
            PdfViewer.file(
              _filePath!,
              controller: _pdfViewerController,
              params: PdfViewerParams(
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                textSelectionParams: PdfTextSelectionParams(
                  enabled: widget.allowTextSelection,
                ),
                sizeDelegateProvider: const PdfViewerSizeDelegateProviderLegacy(
                  maxScale: 8,
                  useAlternativeFitScaleAsMinScale: true,
                  calculateInitialZoom: _fitPageZoom,
                ),
                onViewerReady: _onViewerReady,
              ),
            ),
        ],
      ),
    );
  }

  Widget get _downloadingIcon => _downloading
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : const Icon(Icons.download_rounded);
}

double? _fitPageZoom(
  PdfDocument document,
  PdfViewerController controller,
  double fitZoom,
  double coverZoom,
) => fitZoom;
