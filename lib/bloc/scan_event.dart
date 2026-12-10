part of 'scan_bloc.dart';

abstract class ScanEvent extends Equatable {
  const ScanEvent();

  @override
  List<Object?> get props => [];
}

class ScanRequested extends ScanEvent {
  final ImageSource source;
  const ScanRequested(this.source);

  @override
  List<Object?> get props => [source];
}

class ScanReset extends ScanEvent {
  const ScanReset();
}
