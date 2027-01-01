import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import '../network/api_client.dart';

class OtaService {
  static Future<void> checkForUpdates(
    BuildContext context, {
    bool showNoUpdateMessage = false,
  }) async {
    try {
      final response = await ApiClient.dio.get('/system/version/latest');
      if (response.statusCode == 200) {
        final data = response.data;
        final serverVersionCode = data['version_code'] as int;
        final downloadUrl = data['download_url'] as String;
        final releaseNotes =
            data['release_notes'] as String? ?? 'New version available!';
        final isMandatory = data['is_mandatory'] as bool? ?? false;

        final packageInfo = await PackageInfo.fromPlatform();
        final currentVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

        if (serverVersionCode > currentVersionCode) {
          if (context.mounted) {
            _showUpdateDialog(context, downloadUrl, releaseNotes, isMandatory);
          }
        } else if (showNoUpdateMessage && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('App is up to date!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Failed to check for updates: $e');
      if (showNoUpdateMessage && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to check updates: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  static void _showUpdateDialog(BuildContext context, String downloadUrl,
      String releaseNotes, bool isMandatory) {
    showDialog(
      context: context,
      barrierDismissible: !isMandatory,
      builder: (context) {
        return _UpdateDialog(
          downloadUrl: downloadUrl,
          releaseNotes: releaseNotes,
          isMandatory: isMandatory,
        );
      },
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final String downloadUrl;
  final String releaseNotes;
  final bool isMandatory;

  const _UpdateDialog({
    Key? key,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.isMandatory,
  }) : super(key: key);

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String _statusMessage = '';

  Future<void> _startDownload() async {
    if (Platform.isAndroid) {
      await Permission.requestInstallPackages.request();
      // On some versions we also need storage permissions, but let's assume standard behavior for now.
    }

    setState(() {
      _isDownloading = true;
      _statusMessage = 'Downloading update...';
    });

    try {
      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}/update.apk';

      await Dio().download(
        widget.downloadUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _progress = received / total;
            });
          }
        },
      );

      setState(() {
        _statusMessage = 'Installing...';
      });

      final result = await OpenFilex.open(savePath);
      if (result.type != ResultType.done) {
        setState(() {
          _statusMessage = 'Failed to open APK: ${result.message}';
          _isDownloading = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Download failed: $e';
        _isDownloading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.isMandatory && !_isDownloading,
      child: AlertDialog(
        title: const Text('New Update Available!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.releaseNotes),
            const SizedBox(height: 20),
            if (_isDownloading)
              Column(
                children: [
                  LinearProgressIndicator(
                      value: _progress > 0 ? _progress : null),
                  const SizedBox(height: 8),
                  Text(
                      '${(_progress * 100).toStringAsFixed(1)}% - $_statusMessage',
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
          ],
        ),
        actions: [
          if (!widget.isMandatory && !_isDownloading)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Later', style: TextStyle(color: Colors.grey)),
            ),
          if (!_isDownloading)
            ElevatedButton(
              onPressed: _startDownload,
              child: const Text('Update Now'),
            ),
        ],
      ),
    );
  }
}
