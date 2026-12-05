import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ScreenCaptureProtection extends StatefulWidget {
  const ScreenCaptureProtection({
    required this.child,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final bool enabled;

  @override
  State<ScreenCaptureProtection> createState() =>
      _ScreenCaptureProtectionState();
}

class _ScreenCaptureProtectionState extends State<ScreenCaptureProtection> {
  static const _platformChannel = MethodChannel(
    'com.example.eduethiopia/screen_capture_protection',
  );
  static final Set<Object> _owners = <Object>{};
  static Future<void> _platformQueue = Future<void>.value();
  static Future<void>? _activation;

  final Object _owner = Object();
  bool _active = false;
  bool _ready = false;
  String? _error;

  bool get _requiresAndroidProtection =>
      widget.enabled &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_requiresAndroidProtection) {
      unawaited(_activate());
    } else {
      _ready = true;
    }
  }

  Future<void> _activate() async {
    _active = true;
    try {
      await _acquire(_owner);
      if (!mounted) return;
      setState(() => _ready = true);
    } on PlatformException catch (error, stackTrace) {
      _showProtectionError(error, stackTrace);
    } on MissingPluginException catch (error, stackTrace) {
      _showProtectionError(error, stackTrace);
    }
  }

  void _showProtectionError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'screen capture protection',
        context: ErrorDescription('while enabling Android capture protection'),
      ),
    );
    if (mounted) {
      setState(() {
        _error =
            'This section is unavailable because screen capture protection '
            'could not be enabled.';
      });
    }
  }

  @override
  void dispose() {
    if (_active) {
      _active = false;
      unawaited(_release(_owner));
    }
    super.dispose();
  }

  Future<void> _release(Object owner) async {
    try {
      await _releaseOwner(owner);
    } on PlatformException catch (error, stackTrace) {
      _reportReleaseError(error, stackTrace);
    } on MissingPluginException catch (error, stackTrace) {
      _reportReleaseError(error, stackTrace);
    }
  }

  void _reportReleaseError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'screen capture protection',
        context: ErrorDescription('while disabling Android capture protection'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_requiresAndroidProtection || _ready) return widget.child;
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _error == null
                ? const CircularProgressIndicator()
                : Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          ),
        ),
      ),
    );
  }

  static Future<void> _acquire(Object owner) {
    if (!_owners.add(owner)) return _activation ?? Future<void>.value();
    if (_owners.length == 1) {
      _activation = _setPlatformProtection(true);
    }
    return _activation!;
  }

  static Future<void> _releaseOwner(Object owner) {
    if (!_owners.remove(owner) || _owners.isNotEmpty) {
      return Future<void>.value();
    }
    _activation = null;
    return _setPlatformProtection(false);
  }

  static Future<void> _setPlatformProtection(bool enabled) {
    final completer = Completer<void>();
    _platformQueue = _platformQueue.then((_) async {
      try {
        await _platformChannel.invokeMethod<void>('setEnabled', {
          'enabled': enabled,
        });
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}
