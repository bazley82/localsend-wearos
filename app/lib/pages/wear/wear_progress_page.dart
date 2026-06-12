import 'dart:async';
import 'package:common/model/dto/file_dto.dart';
import 'package:common/model/file_status.dart';
import 'package:common/model/session_status.dart';
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/progress_provider.dart';
import 'package:localsend_app/util/file_size_helper.dart';
import 'package:localsend_app/util/file_speed_helper.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

class WearProgressPage extends StatefulWidget {
  final String sessionId;
  final bool closeSessionOnClose;

  const WearProgressPage({
    required this.sessionId,
    required this.closeSessionOnClose,
    super.key,
  });

  @override
  State<WearProgressPage> createState() => _WearProgressPageState();
}

class _WearProgressPageState extends State<WearProgressPage> with Refena {
  int _totalBytes = 0;
  String? _remainingTime;
  int _lastRemainingTimeUpdate = 0;
  List<FileDto> _files = [];
  Set<String> _selectedFiles = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final receiveSession = ref.read(serverProvider)?.session;
      final sendSession = ref.read(sendProvider)[widget.sessionId];

      setState(() {
        if (receiveSession != null) {
          _files = receiveSession.files.values.map((f) => f.file).toList();
          _selectedFiles = receiveSession.files.values.where((f) => f.status != FileStatus.skipped).map((f) => f.file.id).toSet();
        } else if (sendSession != null) {
          _files = sendSession.files.values.map((f) => f.file).toList();
          _selectedFiles = sendSession.files.values.where((f) => f.status != FileStatus.skipped).map((f) => f.file.id).toSet();
        }
        _totalBytes = _files.where((f) => _selectedFiles.contains(f.id)).fold(0, (prev, curr) => prev + curr.size as int);
      });
    });
  }

  void _exit() async {
    final receiveSession = ref.read(serverProvider)?.session;
    final sendSession = ref.read(sendProvider)[widget.sessionId];
    final status = receiveSession?.status ?? sendSession?.status;

    if (status == SessionStatus.sending) {
      // Prompt/Cancel directly on watch
      if (receiveSession != null) {
        ref.notifier(serverProvider).cancelSession();
      } else if (sendSession != null) {
        ref.notifier(sendProvider).cancelSession(widget.sessionId);
      }
    } else {
      if (receiveSession != null) {
        ref.notifier(serverProvider).closeSession();
      } else if (sendSession != null) {
        ref.notifier(sendProvider).closeSession(widget.sessionId);
      }
    }

    if (mounted) {
      context.popUntilRoot();
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressNotifier = ref.watch(progressProvider);
    final receiveSession = ref.watch(serverProvider.select((s) => s?.session));
    final sendSession = ref.watch(sendProvider)[widget.sessionId];

    final session = receiveSession ?? sendSession;
    if (session == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final status = session.status;
    final currBytes = _files.fold<int>(
      0,
      (prev, curr) => prev + ((progressNotifier.getProgress(sessionId: widget.sessionId, fileId: curr.id) * curr.size).round()),
    );

    final progress = _totalBytes == 0 ? 0.0 : (currBytes / _totalBytes).clamp(0.0, 1.0);
    final isDone = status == SessionStatus.finished || status == SessionStatus.finishedWithErrors;

    // Get current filename
    String fileName = 'Receiving...';
    if (_files.isNotEmpty) {
      final activeFile = _files.firstWhere(
        (f) {
          final fileStatus = receiveSession?.files[f.id]?.status ?? sendSession?.files[f.id]?.status;
          return fileStatus == FileStatus.sending;
        },
        orElse: () => _files.first,
      );
      fileName = receiveSession?.files[activeFile.id]?.desiredName ?? activeFile.fileName;
    }

    // Speed calculation
    final startTime = session.startTime;
    final endTime = session.endTime;
    String speedText = '';
    if (startTime != null && currBytes >= 500 * 1024) {
      final speedInBytes = getFileSpeed(start: startTime, end: endTime ?? DateTime.now().millisecondsSinceEpoch, bytes: currBytes);
      speedText = '${speedInBytes.asReadableFileSize}/s';

      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastRemainingTimeUpdate >= 1000) {
        _remainingTime = getRemainingTime(bytesPerSeconds: speedInBytes, remainingBytes: _totalBytes - currBytes);
        _lastRemainingTimeUpdate = now;
      }
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Circular Progress Indicator (Outer Track)
              SizedBox(
                width: 170,
                height: 170,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: Colors.white10,
                  color: isDone
                      ? (status == SessionStatus.finished ? Colors.green : Colors.red)
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              // Inside content
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // File Name
                  SizedBox(
                    width: 120,
                    child: Text(
                      isDone ? (status == SessionStatus.finished ? 'Success' : 'Failed') : fileName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Progress Percentage
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Speed / Status text
                  Text(
                    isDone ? '' : speedText.isNotEmpty ? speedText : 'Connecting...',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Action button
                  GestureDetector(
                    onTap: _exit,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDone ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDone ? Colors.green : Colors.red,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        isDone ? Icons.check : Icons.close,
                        size: 16,
                        color: isDone ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
