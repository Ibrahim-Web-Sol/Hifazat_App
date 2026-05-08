import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RecordingState {
  final bool isRecording;
  final bool isUploading;
  final String? lastFileUrl;

  RecordingState({
    this.isRecording = false, 
    this.isUploading = false,
    this.lastFileUrl,
  });
}


class RecordingNotifier extends Notifier<RecordingState> {
  final _audioRecorder = AudioRecorder();

  
  @override
  RecordingState build() {
    return RecordingState(); 
  }

  Future<void> startRecording() async {
    if (await _audioRecorder.hasPermission()) {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/evidence_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      
      // Update state
      state = RecordingState(isRecording: true, isUploading: false);
    }
  }

  Future<String?> stopAndUpload() async {
    if (!state.isRecording) return null;

    // Show loading UI
    state = RecordingState(isRecording: false, isUploading: true); 

    final path = await _audioRecorder.stop();

    if (path != null) {
      try {
        final file = File(path);
        final userId = Supabase.instance.client.auth.currentUser?.id ?? 'guest';
        final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.m4a';

        // 1. Upload to Storage Bucket
        await Supabase.instance.client.storage.from('evidence').upload(fileName, file);
        final url = Supabase.instance.client.storage.from('evidence').getPublicUrl(fileName);
        
        // 2. Save log to Database for Evidence Screen
        if (userId != 'guest') {
          await Supabase.instance.client.from('evidence_logs').insert({
            'user_id': userId,
            'file_url': url,
            'title': 'Emergency Audio Recording',
          });
        }

        state = RecordingState(isRecording: false, isUploading: false, lastFileUrl: url);
        return url;
      } catch (e) {
        debugPrint("Cloud Upload Error: $e");
        state = RecordingState(isRecording: false, isUploading: false);
        return null;
      }
    }
    
    state = RecordingState(isRecording: false, isUploading: false);
    return null;
  }
}

// 🌟 THE FIX: Updated to NotifierProvider
final recordingProvider = NotifierProvider<RecordingNotifier, RecordingState>(() {
  return RecordingNotifier();
});