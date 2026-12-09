part of 'scan_bloc.dart';

/// What the scan screen can show.
abstract class ScanState extends Equatable {
  const ScanState();

  @override
  List<Object?> get props => [];
}

/// Empty screen, nothing scanned yet.
class ScanInitial extends ScanState {
  const ScanInitial();
}

/// Photo chosen, OCR running.
class ScanLoading extends ScanState {
  final String imagePath;
  const ScanLoading(this.imagePath);

  @override
  List<Object?> get props => [imagePath];
}

/// OCR finished, label parsed.
class ScanSuccess extends ScanState {
  final String imagePath;
  final CourierLabel label;
  const ScanSuccess(this.imagePath, this.label);

  @override
  List<Object?> get props => [imagePath, label];
}

/// Something went wrong (no text, permission error ...).
class ScanFailure extends ScanState {
  final String message;
  const ScanFailure(this.message);

  @override
  List<Object?> get props => [message];
}