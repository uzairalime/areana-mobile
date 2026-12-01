import 'package:equatable/equatable.dart';

import '../../../core/enums/app_loading.dart';
import '../model/support_ticket.dart';

class SupportState extends Equatable {
  const SupportState({
    this.status = AppLoading.initial,
    this.submitStatus = AppLoading.initial,
    this.errorMessage = '',
    this.tickets = const [],
  });

  final AppLoading status;
  final AppLoading submitStatus;
  final String errorMessage;
  final List<SupportTicket> tickets;

  SupportState copyWith({
    AppLoading? status,
    AppLoading? submitStatus,
    String? errorMessage,
    List<SupportTicket>? tickets,
  }) {
    return SupportState(
      status: status ?? this.status,
      submitStatus: submitStatus ?? this.submitStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      tickets: tickets ?? this.tickets,
    );
  }

  @override
  List<Object?> get props => [status, submitStatus, errorMessage, tickets];
}
