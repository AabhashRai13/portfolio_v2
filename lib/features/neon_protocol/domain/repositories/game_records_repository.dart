import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';

/// The best report card that each level has been finished with.
abstract class GameRecordsRepository {
  ReportCard? bestOf(String levelName);

  void save(String levelName, ReportCard card);
}
