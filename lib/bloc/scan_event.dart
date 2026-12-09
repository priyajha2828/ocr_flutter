part of 'scan_bloc.dart';

/// Things the user can do on the scan screen.
abstract class ScanEvent extends Equatable {
  const ScanEvent();

  @override
  List<Object?> get props => [];
}

/// User tapped Camera or Gallery.
class ScanRequested extends ScanEvent {
  final ImageSource source;
  const ScanRequested(this.source);

  @override
  List<Object?> get props => [source];
}

/// Clear the result and go back to the empty screen.
class ScanReset extends ScanEvent {
  const ScanReset();
}