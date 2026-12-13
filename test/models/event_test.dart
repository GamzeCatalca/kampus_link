import 'package:flutter_test/flutter_test.dart';
import 'package:kampus_link_app/models/event.dart';

void main() {
  group('Event.fromJson tests', () {
    final eventJson = <String, dynamic>{
      'id': 12,
      'title': 'Flutter Workshop',
      'description': 'Introduction to Flutter development',
      'category': 'TECHNOLOGY',
      'location': 'Conference Hall',
      'start_datetime': '2026-12-20T10:00:00Z',
      'end_datetime': '2026-12-20T12:00:00Z',
      'registration_deadline': '2026-12-19T23:59:00Z',
      'capacity': 100,
      'registered_count': 65,
      'remaining_capacity': 35,
      'my_registration_status': 'REGISTERED',
      'cover_image_url': 'https://example.com/event.jpg',
      'status': 'PUBLISHED',
      'club': 5,
      'club_name': 'Software Club',
      'university_name': 'Example University',
    };

    test('Etkinlik bilgilerini doğru okur', () {
      final event = Event.fromJson(eventJson);

      expect(event.id, 12);
      expect(event.title, 'Flutter Workshop');
      expect(event.description, 'Introduction to Flutter development');
      expect(event.category, 'TECHNOLOGY');
      expect(event.location, 'Conference Hall');
      expect(event.status, 'PUBLISHED');
      expect(event.clubId, 5);
      expect(event.clubName, 'Software Club');
      expect(event.universityName, 'Example University');
    });

    test('Tarih alanlarını doğru dönüştürür', () {
      final event = Event.fromJson(eventJson);

      expect(event.startDateTime, DateTime.parse('2026-12-20T10:00:00Z'));

      expect(event.endDateTime, DateTime.parse('2026-12-20T12:00:00Z'));

      expect(
        event.registrationDeadline,
        DateTime.parse('2026-12-19T23:59:00Z'),
      );
    });

    test('Kontenjan bilgilerini doğru okur', () {
      final event = Event.fromJson(eventJson);

      expect(event.capacity, 100);
      expect(event.registeredCount, 65);
      expect(event.remainingCapacity, 35);
    });

    test('Kayıt durumunu doğru okur', () {
      final registeredEvent = Event.fromJson(eventJson);

      expect(registeredEvent.myRegistrationStatus, 'REGISTERED');

      final waitlistedJson = Map<String, dynamic>.from(eventJson);
      waitlistedJson['my_registration_status'] = 'WAITLISTED';

      final waitlistedEvent = Event.fromJson(waitlistedJson);

      expect(waitlistedEvent.myRegistrationStatus, 'WAITLISTED');
    });

    test('Opsiyonel alanlar null olduğunda hata oluşturmaz', () {
      final json = Map<String, dynamic>.from(eventJson);

      json['registration_deadline'] = null;
      json['capacity'] = null;
      json['remaining_capacity'] = null;
      json['my_registration_status'] = null;
      json['registered_count'] = null;

      final event = Event.fromJson(json);

      expect(event.registrationDeadline, isNull);
      expect(event.capacity, isNull);
      expect(event.remainingCapacity, isNull);
      expect(event.myRegistrationStatus, isNull);
      expect(event.registeredCount, 0);
    });

    test(
      'Kategori ve metin alanları eksik olduğunda varsayılan değer kullanır',
      () {
        final json = Map<String, dynamic>.from(eventJson);

        json.remove('category');
        json.remove('title');
        json.remove('description');
        json.remove('location');
        json.remove('cover_image_url');
        json.remove('status');
        json.remove('club_name');
        json.remove('university_name');

        final event = Event.fromJson(json);

        expect(event.category, 'OTHER');
        expect(event.title, '');
        expect(event.description, '');
        expect(event.location, '');
        expect(event.coverImageUrl, '');
        expect(event.status, '');
        expect(event.clubName, '');
        expect(event.universityName, '');
      },
    );
  });
}
