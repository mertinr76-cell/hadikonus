import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/features/profile/data/gender.dart';

void main() {
  test('normalize aliases', () {
    expect(ProfileGender.normalize('Male'), ProfileGender.male);
    expect(ProfileGender.normalize('kadın'), ProfileGender.female);
    expect(ProfileGender.normalize('kadin'), ProfileGender.female);
    expect(ProfileGender.normalize(null), ProfileGender.unspecified);
  });

  test('voice ring colors differ by gender', () {
    expect(
      ProfileGender.voiceRingColor(ProfileGender.male),
      isNot(ProfileGender.voiceRingColor(ProfileGender.female)),
    );
    // Erkek mavi ton, kadın mor ton
    expect(
      ProfileGender.voiceRingColor(ProfileGender.male).blue,
      greaterThan(ProfileGender.voiceRingColor(ProfileGender.male).red),
    );
    expect(
      ProfileGender.voiceRingColor(ProfileGender.female).red,
      greaterThan(50),
    );
  });
}
