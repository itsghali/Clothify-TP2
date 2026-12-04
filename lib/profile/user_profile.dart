typedef ProfileDetails = ({
  DateTime birthday,
  String address,
  String postalCode,
  String city,
});

class UserProfile {
  const UserProfile({required this.login, required this.details});

  final String login;
  final ProfileDetails details;
}
