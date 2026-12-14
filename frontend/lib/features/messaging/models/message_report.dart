import 'messaging_enums.dart';
import 'messaging_json.dart';

class ReportMessageRequest {
  const ReportMessageRequest({required this.reason, this.description});

  final MessageReportReason reason;
  final String? description;

  Map<String, dynamic> toJson() => {
    'reason': reason.wireValue,
    'description': description,
  };
}

class MessageReportResponse {
  const MessageReportResponse({
    required this.reportId,
    required this.status,
    required this.createdAtUtc,
  });

  final String reportId;
  final MessageReportStatus status;
  final DateTime createdAtUtc;

  factory MessageReportResponse.fromJson(Map<String, dynamic> json) =>
      MessageReportResponse(
        reportId: json['reportId'] as String,
        status: MessageReportStatus.fromJson(json['status']),
        createdAtUtc: messagingDate(json['createdAtUtc']),
      );
}
