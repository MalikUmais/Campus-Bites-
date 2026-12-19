class AccountAccess {
  const AccountAccess({this.admin = false, this.hutId});
  final bool admin;
  final String? hutId;

  bool canEdit(String id) => admin || hutId == id;
}
