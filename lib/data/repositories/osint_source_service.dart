import '../../models/finding.dart';
import '../../models/investigation.dart';

abstract class OsintSourceService {
  String get id;
  String get displayName;

  bool supports(Investigation investigation);

  Future<List<Finding>> search(Investigation investigation);
}
