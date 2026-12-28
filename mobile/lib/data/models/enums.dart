enum ShopType {
  barbershop('barbershop', 'Barbershop / Salon'),
  clinic('clinic', 'Clinic / Medical'),
  government('government', 'Government / Service Desk'),
  restaurant('restaurant', 'Restaurant / Cafe'),
  other('other', 'Other Business');

  const ShopType(this.value, this.label);

  final String value;
  final String label;

  static ShopType fromString(String? raw) {
    return ShopType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ShopType.other,
    );
  }
}

enum ShopStatus {
  active('active'),
  suspended('suspended');

  const ShopStatus(this.value);

  final String value;

  static ShopStatus fromString(String? raw) {
    return ShopStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ShopStatus.active,
    );
  }
}

enum TicketStatus {
  waiting('waiting', 'Waiting in line'),
  called('called', "It's your turn!"),
  inService('in_service', 'In service'),
  done('done', 'Completed'),
  skipped('skipped', 'Skipped'),
  cancelled('cancelled', 'Cancelled'),
  noShow('no_show', 'Marked as no-show');

  const TicketStatus(this.value, this.displayLabel);

  final String value;
  final String displayLabel;

  bool get isActive =>
      this == TicketStatus.waiting ||
      this == TicketStatus.called ||
      this == TicketStatus.inService;

  static TicketStatus fromString(String? raw) {
    return TicketStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => TicketStatus.waiting,
    );
  }
}

enum UserRole {
  owner('owner'),
  staff('staff');

  const UserRole(this.value);

  final String value;

  static UserRole fromString(String? raw) {
    return UserRole.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => UserRole.staff,
    );
  }
}
