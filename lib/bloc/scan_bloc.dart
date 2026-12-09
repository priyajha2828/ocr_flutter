import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../models/courier_label.dart';
import '../services/label_parser.dart';
import '../services/ocr_service.dart';

part 'scan_event.dart';
part 'scan_state.dart';

class ScanBloc extends Bloc<ScanEvent, ScanState> {
  final OcrService _ocr;
  final ImagePicker _picker;

  ScanBloc({OcrService? ocr, ImagePicker? picker})
      : _ocr = ocr ?? OcrService(),
        _picker = picker ?? ImagePicker(),
        super(const ScanInitial()) {
    on<ScanRequested>(_onRequested);
    on<ScanReset>((_, emit) => emit(const ScanInitial()));
  }

  Future<void> _onRequested(
      ScanRequested event, Emitter<ScanState> emit) async {
    try {
      final file = await _picker.pickImage(source: event.source);
      if (file == null) return; // user cancelled

      emit(ScanLoading(file.path));
      final result = await _ocr.scan(file.path);

      if (result.text.trim().isEmpty && result.codes.isEmpty) {
        emit(const ScanFailure(
            'No text found. Try a sharper, well-lit, flat photo of the label.'));
        return;
      }

      final label = LabelParser.parse(result.text, result.blocks, result.codes);
      emit(ScanSuccess(file.path, label));
    } catch (e) {
      emit(ScanFailure('Scan failed: $e'));
    }
  }

  @override
  Future<void> close() async {
    await _ocr.dispose();
    return super.close();
  }
}