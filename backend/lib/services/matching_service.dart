import 'report_match_scoring.dart';

export 'report_match_scoring.dart';

class MatchingService {
  const MatchingService();

  ReportMatchEvaluation compare(
    ReportMatchEvidence lost,
    ReportMatchEvidence found,
  ) => evaluateReportMatch(lost, found);
}
