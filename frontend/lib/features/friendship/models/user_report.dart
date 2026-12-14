import 'social_enums.dart';
import 'social_target_request.dart';

class UserReportRequest {
  const UserReportRequest({
    required this.target,
    required this.reason,
    this.description,
  });

  final SocialTargetRequest target;
  final UserReportReason reason;
  final String? description;

  Map<String, dynamic> toJson() => {
    'target': target.toJson(),
    'reason': reason.wireValue,
    'description': description,
  };
}

class UserReportResponse {
  const UserReportResponse({
    required this.reportId,
    required this.status,
    required this.createdAtUtc,
  });

  final String reportId;
  final UserReportStatus status;
  final DateTime createdAtUtc;

  factory UserReportResponse.fromJson(Map<String, dynamic> json) {
    return UserReportResponse(
      reportId: json['reportId'] as String,
      status: UserReportStatus.fromJson(json['status']),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String).toUtc(),
    );
  }
}
