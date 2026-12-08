import 'package:athar_user_data/athar_user_data.dart';

/// The user repositories the features use, as interfaces (tests pass in-memory fakes).
final class UserData {
  const UserData({required this.profiles, required this.progress, required this.bookmarks, required this.sessions, required this.settings});

  factory UserData.fromDrift(DriftUserRepositories r) =>
      UserData(profiles: r, progress: r, bookmarks: r, sessions: r, settings: r);

  final ProfilesRepository profiles;
  final ProgressRepository progress;
  final BookmarksRepository bookmarks;
  final SessionsRepository sessions;
  final SettingsRepository settings;
}
