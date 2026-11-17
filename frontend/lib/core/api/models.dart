import 'dart:convert';

class MusikaUser {
  final String id;
  final String role;
  final String name;
  final String email;
  final String location;
  final String? photoUrl;
  final String? createdAt;

  MusikaUser({required this.id, required this.role, required this.name, required this.email, required this.location, this.photoUrl, this.createdAt});

  factory MusikaUser.fromJson(Map<String, dynamic> j) => MusikaUser(
        id: j['id'].toString(),
        role: j['role'].toString(),
        name: j['name'].toString(),
        email: j['email'].toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Musician {
  final String id;
  final String name;
  final String email;
  final String location;
  final String? photoUrl;
  final List<String> genres;
  final String bio;
  final double rateMin;
  final bool available;
  final String? demoLink;
  final double? averageRating;
  final int reviewCount;
  final List<Review> reviews;

  Musician({
    required this.id,
    required this.name,
    required this.email,
    required this.location,
    required this.genres,
    required this.bio,
    required this.rateMin,
    required this.available,
    this.photoUrl,
    this.demoLink,
    this.averageRating,
    this.reviewCount = 0,
    this.reviews = const [],
  });

  double get rate => rateMin;

  factory Musician.fromJson(Map<String, dynamic> j) => Musician(
        id: j['id'].toString(),
        name: j['name'].toString(),
        email: j['email'].toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        genres: ((j['genres'] as List?) ?? []).map((e) => e.toString()).toList(),
        bio: (j['bio'] ?? '').toString(),
        rateMin: double.tryParse(j['rate_min']?.toString() ?? '0') ?? 0,
        available: (j['available'] ?? false) == true,
        demoLink: j['demo_link']?.toString(),
        averageRating: j['average_rating'] == null ? null : double.tryParse(j['average_rating'].toString()),
        reviewCount: j['review_count'] is int ? j['review_count'] as int : int.tryParse(j['review_count']?.toString() ?? '0') ?? 0,
        reviews: ((j['reviews'] as List?) ?? []).map((e) => Review.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Gig {
  final String id;
  final String clientId;
  final String? clientName;
  final String? clientPhotoUrl;
  final String title;
  final String genreNeeded;
  final String location;
  final String? date;
  final double budget;
  final String description;
  final String status;
  final int applicantCount;

  /// Whether the signed-in user may leave a review for this gig.
  final bool canReview;

  /// Whether the signed-in user has already reviewed this gig.
  final bool hasReviewed;

  final String? createdAt;

  Gig({
    required this.id,
    required this.clientId,
    this.clientName,
    this.clientPhotoUrl,
    required this.title,
    required this.genreNeeded,
    required this.location,
    this.date,
    required this.budget,
    required this.description,
    required this.status,
    this.applicantCount = 0,
    this.canReview = false,
    this.hasReviewed = false,
    this.createdAt,
  });

  factory Gig.fromJson(Map<String, dynamic> j) => Gig(
        id: j['id'].toString(),
        clientId: (j['client_id'] ?? '').toString(),
        clientName: j['client_name']?.toString(),
        clientPhotoUrl: j['client_photo_url']?.toString(),
        title: j['title'].toString(),
        genreNeeded: (j['genre_needed'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        date: j['date']?.toString(),
        budget: double.tryParse(j['budget']?.toString() ?? '0') ?? 0,
        description: (j['description'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        applicantCount: j['applicant_count'] is int ? j['applicant_count'] as int : int.tryParse(j['applicant_count']?.toString() ?? '0') ?? 0,
        canReview: (j['can_review'] ?? false) == true,
        hasReviewed: (j['has_reviewed'] ?? false) == true,
        createdAt: j['created_at']?.toString(),
      );
}

class GigApplication {
  final String id;
  final String gigId;
  final String musicianId;
  final String? musicianName;
  final String? gigTitle;
  final String? gigStatus;
  final String message;
  final String? demoLink;
  final String status;
  final String? createdAt;

  GigApplication({
    required this.id,
    required this.gigId,
    required this.musicianId,
    this.musicianName,
    this.gigTitle,
    this.gigStatus,
    required this.message,
    this.demoLink,
    required this.status,
    this.createdAt,
  });

  factory GigApplication.fromJson(Map<String, dynamic> j) => GigApplication(
        id: j['id'].toString(),
        gigId: (j['gig_id'] ?? '').toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        gigTitle: j['gig_title']?.toString(),
        gigStatus: j['gig_status']?.toString(),
        message: (j['message'] ?? '').toString(),
        demoLink: j['demo_link']?.toString(),
        status: (j['status'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Invite {
  final String id;
  final String recruiterId;
  final String? recruiterName;
  final String musicianId;
  final String? musicianName;
  final String message;
  final String status;
  final String? createdAt;

  Invite({
    required this.id,
    required this.recruiterId,
    this.recruiterName,
    required this.musicianId,
    this.musicianName,
    required this.message,
    required this.status,
    this.createdAt,
  });

  factory Invite.fromJson(Map<String, dynamic> j) => Invite(
        id: j['id'].toString(),
        recruiterId: (j['recruiter_id'] ?? '').toString(),
        recruiterName: j['recruiter_name']?.toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        message: (j['message'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Review {
  final String id;
  final String toUserId;
  final String? toUserName;
  final String fromUserId;
  final String? fromUserName;
  final String gigId;
  final int rating;
  final String comment;
  final String? createdAt;

  Review({
    required this.id,
    required this.toUserId,
    this.toUserName,
    required this.fromUserId,
    this.fromUserName,
    required this.gigId,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id'].toString(),
        toUserId: (j['to_user_id'] ?? '').toString(),
        toUserName: j['to_user_name']?.toString(),
        fromUserId: (j['from_user_id'] ?? '').toString(),
        fromUserName: j['from_user_name']?.toString(),
        gigId: (j['gig_id'] ?? '').toString(),
        rating: j['rating'] is int ? j['rating'] as int : int.tryParse(j['rating']?.toString() ?? '0') ?? 0,
        comment: (j['comment'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

/// The signed-in user's own profile, as the dashboard shows it.
class DashboardProfile {
  final String name;
  final String location;
  final String? photoUrl;
  final String role;
  final List<String> genres;
  final bool available;

  /// How much of the profile is filled in, 0-100.
  final int strength;

  /// The parts that are not filled in, as friendly labels.
  final List<String> missing;

  DashboardProfile({
    required this.name,
    required this.location,
    required this.role,
    this.photoUrl,
    this.genres = const [],
    this.available = true,
    this.strength = 0,
    this.missing = const [],
  });

  factory DashboardProfile.fromJson(Map<String, dynamic> j) => DashboardProfile(
        name: (j['name'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        role: (j['role'] ?? '').toString(),
        genres: ((j['genres'] as List?) ?? []).map((e) => e.toString()).toList(),
        available: (j['available'] ?? true) == true,
        strength: int.tryParse(j['strength']?.toString() ?? '0') ?? 0,
        missing: ((j['missing'] as List?) ?? []).map((e) => e.toString()).toList(),
      );

  /// "Add a photo and a bio so venues recognise you."
  String hint(String audience) {
    if (missing.isEmpty) return 'Your profile is looking sharp.';
    final list = missing.length == 1
        ? missing.first
        : '${missing.sublist(0, missing.length - 1).join(', ')} and ${missing.last}';
    return 'Add $list so $audience recognise you.';
  }
}

class Dashboard {
  final String role;
  final Map<String, dynamic> raw;
  final List<dynamic> recentActivity;

  Dashboard({required this.role, required this.raw, this.recentActivity = const []});

  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
        role: (j['role'] ?? '').toString(),
        raw: j,
        recentActivity: ((j['recent_activity'] as List?) ?? []).toList(),
      );

  int? get(String key) => raw[key] is int ? raw[key] as int : int.tryParse(raw[key]?.toString() ?? '');
  double? getD(String key) => raw[key] == null ? null : double.tryParse(raw[key].toString());

  DashboardProfile? get profile {
    final p = raw['profile'];
    if (p is Map<String, dynamic>) return DashboardProfile.fromJson(p);
    return null;
  }

  /// How many things are waiting for this user to answer.
  int get replyNeededCount => get('reply_needed_count') ?? 0;

  /// Who is waiting on the user.
  String? get replyNeededFrom => raw['reply_needed_from']?.toString();

  /// What the wait is about (the gig title, for an application).
  String? get replyNeededContext => raw['reply_needed_context']?.toString();
}

class MusikaPage<T> {
  final List<T> items;
  final int total;
  final int limit;
  final int offset;
  MusikaPage({required this.items, required this.total, required this.limit, required this.offset});
}

MusikaPage<T> pageFrom<T>(Map<String, dynamic> j, T Function(Map<String, dynamic>) parse) {
  final list = ((j['items'] as List?) ?? []).map((e) => parse(e as Map<String, dynamic>)).toList();
  return MusikaPage<T>(
    items: list,
    total: j['total'] is int ? j['total'] as int : int.tryParse(j['total']?.toString() ?? '0') ?? 0,
    limit: j['limit'] is int ? j['limit'] as int : int.tryParse(j['limit']?.toString() ?? '20') ?? 20,
    offset: j['offset'] is int ? j['offset'] as int : int.tryParse(j['offset']?.toString() ?? '0') ?? 0,
  );
}

String prettyJson(Map<String, dynamic> j) => const JsonEncoder.withIndent('  ').convert(j);
