import 'package:equatable/equatable.dart';

import '../../../core/deep_link/deep_link_uri.dart';

enum LegalDocType { terms, privacy, refunds, about, licences }

extension LegalDocTypeX on LegalDocType {
  String get path => switch (this) {
    .terms => 'terms',
    .privacy => 'privacy',
    .refunds => 'refunds',
    .about => 'about',
    .licences => 'licences',
  };

  String get title => switch (this) {
    .terms => 'Terms of service',
    .privacy => 'Privacy policy',
    .refunds => 'Cancellation and refunds',
    .about => 'About us',
    .licences => 'Open source licences',
  };

  /// Public page on the flavor website. The app opens this in the browser.
  String get webUrl => '$kPublicWebOrigin/$path';
}

class LegalSection extends Equatable {
  const LegalSection({required this.heading, required this.body});

  final String heading;
  final String body;

  @override
  List<Object?> get props => [heading, body];
}

class LegalDoc extends Equatable {
  const LegalDoc({
    required this.type,
    required this.title,
    required this.sections,
    this.updatedLabel = '',
  });

  /// Bundled refund copy for the venue page. Full policy lives on the web.
  factory LegalDoc.of(LegalDocType type) => switch (type) {
    .refunds => const LegalDoc(
      type: .refunds,
      title: 'Cancellation and refunds',
      updatedLabel: 'Last updated Oct 2026',
      sections: [
        LegalSection(
          heading: 'Free window',
          body: 'Cancel for free up to 2 hours before your slot starts, unless the venue shows a different policy.',
        ),
        LegalSection(
          heading: 'Late cancellations',
          body: 'After the free window, venues may charge a fee. Online payments are refunded to the original method within 5–7 days.',
        ),
      ],
    ),
    _ => throw ArgumentError.value(type, 'type', 'No bundled copy'),
  };

  final LegalDocType type;
  final String title;
  final String updatedLabel;
  final List<LegalSection> sections;

  @override
  List<Object?> get props => [type, title, updatedLabel, sections];
}
