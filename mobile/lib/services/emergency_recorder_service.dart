import 'dart:io';

import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class RecordingStatus {
  const RecordingStatus({
    required this.isRecording,
    this.savedPath,
    this.error,
    this.permissionDenied = false,
  });

  final bool isRecording;
  final String? savedPath;
  final String? error;
  final bool permissionDenied;
}

/// Real camera + microphone emergency recording helper.
/// Strictly respects platform/permission boundaries and NEVER throws to block SOS.
class EmergencyRecorderService {
  CameraController? _controller;
  bool _recording = false;
  String? _lastError;

  bool get isRecording => _recording;
  String? get lastError => _lastError;
  CameraController? get controller => _controller;

  Future<RecordingStatus> startRecording() async {
    if (_recording) {
      return const RecordingStatus(isRecording: true);
    }
    try {
      final camPerm = await Permission.camera.request();
      final micPerm = await Permission.microphone.request();
      if (!camPerm.isGranted) {
        _lastError = 'Camera permission denied. SOS alerts continue without video.';
        return RecordingStatus(isRecording: false, error: _lastError, permissionDenied: true);
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _lastError = 'No camera detected on this device.';
        return RecordingStatus(isRecording: false, error: _lastError);
      }
      final chosen = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final ctrl = CameraController(
        chosen,
        ResolutionPreset.medium,
        enableAudio: micPerm.isGranted,
      );
      await ctrl.initialize();
      await ctrl.startVideoRecording();
      _controller = ctrl;
      _recording = true;
      _lastError = null;
      return const RecordingStatus(isRecording: true);
    } catch (e) {
      _lastError = 'Emergency recording could not start on this device.';
      return RecordingStatus(isRecording: false, error: _lastError);
    }
  }

  Future<RecordingStatus> stopAndSaveLocal({String? eventId}) async {
    if (!_recording || _controller == null) {
      return const RecordingStatus(isRecording: false);
    }
    try {
      final xfile = await _controller!.stopVideoRecording();
      await _controller!.dispose();
      _controller = null;
      _recording = false;

      final dir = await getApplicationDocumentsDirectory();
      final vaultDir = Directory('${dir.path}/guardx_evidence');
      if (!await vaultDir.exists()) {
        await vaultDir.create(recursive: true);
      }
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final prefix = eventId != null && eventId.isNotEmpty ? eventId.substring(0, eventId.length.clamp(0, 8)) : 'sos';
      final targetPath = '${vaultDir.path}/guardx_${prefix}_$stamp.mp4';
      await File(xfile.path).copy(targetPath);
      return RecordingStatus(isRecording: false, savedPath: targetPath);
    } catch (e) {
      _recording = false;
      _controller = null;
      return const RecordingStatus(
        isRecording: false,
        error: 'Recording stopped, but file could not be saved locally.',
      );
    }
  }

  Future<void> dispose() async {
    try {
      if (_recording && _controller != null) {
        await _controller!.stopVideoRecording();
      }
      await _controller?.dispose();
    } catch (_) {}
    _controller = null;
    _recording = false;
  }
}
