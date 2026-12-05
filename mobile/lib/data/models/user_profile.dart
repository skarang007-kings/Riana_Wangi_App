class UserProfile {
  final String name;
  final String email;
  final String phone;
  final String membershipId;
  final String membershipTier;
  final int rewardPoints;
  final int totalOrders;
  final bool isGuest;

  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.membershipId,
    required this.membershipTier,
    required this.rewardPoints,
    required this.totalOrders,
    this.isGuest = false,
  });

  static const demoCustomer = UserProfile(
    name: 'Nadia Putri',
    email: 'nadia.putri@rianawangi.id',
    phone: '+62 812-8490-3210',
    membershipId: 'RW-SLV-04821',
    membershipTier: 'Silver Member',
    rewardPoints: 1250,
    totalOrders: 6,
  );

  static const guestCustomer = UserProfile(
    name: 'Tamu',
    email: 'guest@rianawangi.id',
    phone: '-',
    membershipId: 'RW-GUEST',
    membershipTier: 'Regular Member',
    rewardPoints: 0,
    totalOrders: 0,
    isGuest: true,
  );
}
