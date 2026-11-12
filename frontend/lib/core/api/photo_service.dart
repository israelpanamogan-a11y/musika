/// Picking and uploading a profile photo.
///
/// The picker sits behind a provider so widget tests can swap in a fake
/// instead of opening a real file dialog.
library;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';

/// A file the user chose.
class PickedPhoto {
  final String name;
  final List<int> bytes;

  const PickedPhoto({required this.name, required this.bytes});
}

/// Opens the platform file dialog.
abstract class PhotoPicker {
  Future<PickedPhoto?> pick();
}

/// The real picker, backed by `file_picker`.
class FilePickerPhotoPicker implements PhotoPicker {
  const FilePickerPhotoPicker();

  @override
  Future<PickedPhoto?> pick() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return null;
    final file = files.first;
    final bytes = await file.readAsBytes();
    return PickedPhoto(name: file.name, bytes: bytes);
  }
}

/// What happened when the user tried to change their photo.
class PhotoUploadOutcome {
  /// The new public path, or null when the photo was removed / cancelled.
  final String? photoUrl;

  /// A human-readable reason it failed, or null on success.
  final String? error;

  /// True when the user simply closed the file dialog.
  final bool cancelled;

  const PhotoUploadOutcome.success(this.photoUrl) : error = null, cancelled = false;
  const PhotoUploadOutcome.failure(this.error) : photoUrl = null, cancelled = false;
  const PhotoUploadOutcome.cancel() : photoUrl = null, error = null, cancelled = true;
}

final photoPickerProvider = Provider<PhotoPicker>((_) => const FilePickerPhotoPicker());

final photoServiceProvider = Provider<PhotoService>(
  (ref) => PhotoService(dio: ref.watch(dioProvider), picker: ref.watch(photoPickerProvider)),
);

class PhotoService {
  final Dio dio;
  final PhotoPicker picker;

  const PhotoService({required this.dio, required this.picker});

  /// Ask the user for an image and upload it.
  Future<PhotoUploadOutcome> pickAndUpload() async {
    final PickedPhoto? picked;
    try {
      picked = await picker.pick();
    } catch (_) {
      return const PhotoUploadOutcome.failure('Could not open the file picker.');
    }
    if (picked == null) return const PhotoUploadOutcome.cancel();

    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(picked.bytes, filename: picked.name),
    });
    try {
      final res = await dio.post('/profile/photo', data: form);
      return PhotoUploadOutcome.success(res.data['photo_url']?.toString());
    } on DioException catch (e) {
      return PhotoUploadOutcome.failure(parseDioError(e).message);
    }
  }

  /// Remove the current photo.
  Future<PhotoUploadOutcome> remove() async {
    try {
      final res = await dio.delete('/profile/photo');
      return PhotoUploadOutcome.success(res.data['photo_url']?.toString());
    } on DioException catch (e) {
      return PhotoUploadOutcome.failure(parseDioError(e).message);
    }
  }
}
