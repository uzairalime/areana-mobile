import 'package:arana360/features/profile/model/legal_doc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each legal tab points at its public Sportivo page', () {
    expect(LegalDocType.terms.webUrl, 'https://sportivo.pk/terms');
    expect(LegalDocType.privacy.webUrl, 'https://sportivo.pk/privacy');
    expect(LegalDocType.refunds.webUrl, 'https://sportivo.pk/refunds');
    expect(LegalDocType.about.webUrl, 'https://sportivo.pk/about');
    expect(LegalDocType.licences.webUrl, 'https://sportivo.pk/licences');
  });
}
