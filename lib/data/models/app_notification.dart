/// In-app notification shown in the notification centre while the app is open.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.route,
    required this.receivedAt,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final String? route;
  final DateTime receivedAt;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        route: route,
        receivedAt: receivedAt,
        read: read ?? this.read,
      );
}
