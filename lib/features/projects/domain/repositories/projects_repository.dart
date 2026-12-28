import 'package:my_portfolio/features/projects/domain/models/project_summary.dart';

abstract class ProjectsRepository {
  List<FeaturedProject> getFeaturedProjects();

  /// Featured first, then the rest.
  List<ProjectSummary> getAllProjects();
}
