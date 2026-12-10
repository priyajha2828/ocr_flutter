part of 'scan_bloc.dart';

abstract class ScanState extends Equatable {
  const ScanState();

  @override
  List<Object?> get props => [];
}

class ScanInitial extends ScanState {
  const ScanInitial();
}

class ScanLoading extends ScanState {
  final String imagePath;
  const ScanLoading(this.imagePath);

  @override
  List<Object?> get props => [imagePath];
}

class ScanSuccess extends ScanState {
  final String imagePath;
  final CourierLabel label;
  const ScanSuccess(this.imagePath, this.label);

  @override
  List<Object?> get props => [imagePath, label];
}

class ScanFailure extends ScanState {
  final String message;
  const ScanFailure(this.message);

  @override
  List<Object?> get props => [message];
}
