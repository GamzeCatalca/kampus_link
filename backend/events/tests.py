
from datetime import timedelta

from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APITestCase

from universities.models import University
from clubs.models import Club
from .models import Event
from registrations.models import Registration

User = get_user_model()


class EventAPITests(APITestCase):

    def setUp(self):
        self.university = University.objects.create(
            name="Event Test University",
        )

        self.student = User.objects.create_user(
            username="event_test_student",
            password="StrongPass123!",
            role="STUDENT",
        )

        self.representative = User.objects.create_user(
            username="event_test_rep",
            password="StrongPass123!",
            role="CLUB_REP",
        )

        self.other_representative = User.objects.create_user(
            username="other_event_rep",
            password="StrongPass123!",
            role="CLUB_REP",
        )

        self.club = Club.objects.create(
            university=self.university,
            name="Event Test Club",
            representative=self.representative,
            status=Club.Status.APPROVED,
        )

        self.other_club = Club.objects.create(
            university=self.university,
            name="Other Event Test Club",
            representative=self.other_representative,
            status=Club.Status.APPROVED,
        )

        self.start = timezone.now() + timedelta(days=5)
        self.end = self.start + timedelta(hours=2)

        self.published_event = Event.objects.create(
            club=self.club,
            title="Published Test Event",
            description="A published test event.",
            location="Istanbul",
            start_datetime=self.start,
            end_datetime=self.end,
            status=Event.Status.PUBLISHED,
            created_by=self.representative,
        )

        self.draft_event = Event.objects.create(
            club=self.club,
            title="Draft Test Event",
            description="A draft test event.",
            location="Istanbul",
            start_datetime=self.start,
            end_datetime=self.end,
            status=Event.Status.DRAFT,
            created_by=self.representative,
        )

    def event_payload(self, club_id):
        return {
            "club": club_id,
            "title": "New Test Event",
            "description": "An event created during testing.",
            "location": "Istanbul",
            "start_datetime": self.start.isoformat(),
            "end_datetime": self.end.isoformat(),
        }

    def test_public_list_shows_only_published_events(self):
        response = self.client.get("/api/events/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(self.published_event.id, returned_ids)
        self.assertNotIn(self.draft_event.id, returned_ids)

    def test_student_cannot_create_event(self):
        self.client.force_authenticate(user=self.student)

        response = self.client.post(
            "/api/events/create/",
            self.event_payload(self.club.id),
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_representative_can_create_event_for_own_club(self):
        self.client.force_authenticate(user=self.representative)

        response = self.client.post(
            "/api/events/create/",
            self.event_payload(self.club.id),
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        event = Event.objects.get(title="New Test Event")

        self.assertEqual(event.club, self.club)
        self.assertEqual(event.created_by, self.representative)
        self.assertEqual(event.status, Event.Status.DRAFT)

    def test_representative_cannot_create_event_for_another_club(self):
        self.client.force_authenticate(user=self.representative)

        response = self.client.post(
            "/api/events/create/",
            self.event_payload(self.other_club.id),
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_representative_cannot_update_another_clubs_event(self):
        self.client.force_authenticate(user=self.other_representative)

        response = self.client.patch(
            f"/api/events/{self.published_event.id}/update/",
            {"title": "Unauthorized Update"},
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_draft_event_is_not_publicly_accessible(self):
        response = self.client.get(
            f"/api/events/{self.draft_event.id}/"
        )

        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_event_category_is_returned_in_api(self):
        self.published_event.category = Event.Category.TECHNOLOGY
        self.published_event.save()

        response = self.client.get("/api/events/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        event_data = next(
            item
            for item in response.data["results"]
            if item["id"] == self.published_event.id
        )

        self.assertEqual(
            event_data["category"],
            Event.Category.TECHNOLOGY,
        )

    def test_event_list_can_be_filtered_by_category(self):
        self.published_event.category = Event.Category.TECHNOLOGY
        self.published_event.save()

        response = self.client.get(
            "/api/events/",
            {"category": "TECHNOLOGY"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(self.published_event.id, returned_ids)

    def test_invalid_category_returns_empty_results(self):
        response = self.client.get(
            "/api/events/",
            {"category": "INVALID_CATEGORY"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["results"], [])

    def test_event_list_can_be_searched_by_title(self):
        response = self.client.get(
            "/api/events/",
            {"search": "Published Test Event"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(self.published_event.id, returned_ids)
        self.assertNotIn(self.draft_event.id, returned_ids)

    def test_event_list_can_be_filtered_by_club(self):
        other_event = Event.objects.create(
            club=self.other_club,
            title="Other Club Event",
            description="An event from another club.",
            location="Istanbul",
            start_datetime=self.start + timedelta(days=1),
            end_datetime=self.end + timedelta(days=1),
            status=Event.Status.PUBLISHED,
            created_by=self.other_representative,
        )

        response = self.client.get(
            "/api/events/",
            {"club": self.other_club.id},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(other_event.id, returned_ids)
        self.assertNotIn(self.published_event.id, returned_ids)

    def test_event_list_can_be_filtered_by_university(self):
        other_university = University.objects.create(
            name="Another Test University",
        )

        other_representative = User.objects.create_user(
            username="university_filter_rep",
            password="StrongPass123!",
            role="CLUB_REP",
        )

        other_club = Club.objects.create(
            university=other_university,
            name="University Filter Club",
            representative=other_representative,
            status=Club.Status.APPROVED,
        )

        other_event = Event.objects.create(
            club=other_club,
            title="University Filter Event",
            description="An event at another university.",
            location="Ankara",
            start_datetime=self.start + timedelta(days=1),
            end_datetime=self.end + timedelta(days=1),
            status=Event.Status.PUBLISHED,
            created_by=other_representative,
        )

        response = self.client.get(
            "/api/events/",
            {"university": other_university.id},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(other_event.id, returned_ids)
        self.assertNotIn(self.published_event.id, returned_ids)

    def test_event_list_can_be_ordered_by_title(self):
        response = self.client.get(
            "/api/events/",
            {"ordering": "title"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        titles = [
            item["title"] for item in response.data["results"]
        ]

        self.assertEqual(titles, sorted(titles))

   
    def test_event_list_supports_page_size_parameter(self):
        second_event = Event.objects.create(
            club=self.club,
            title="Second Published Event",
            description="Another published test event.",
            location="Istanbul",
            start_datetime=self.start + timedelta(days=1),
            end_datetime=self.end + timedelta(days=1),
            status=Event.Status.PUBLISHED,
            created_by=self.representative,
        )

        response = self.client.get(
            "/api/events/",
            {"page_size": 1},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["results"]), 1)
        self.assertIsNotNone(response.data["next"])

        second_page = self.client.get(
            response.data["next"],
        )

        self.assertEqual(
            second_page.status_code,
            status.HTTP_200_OK,
        )
        self.assertEqual(len(second_page.data["results"]), 1)

        returned_ids = [
            response.data["results"][0]["id"],
            second_page.data["results"][0]["id"],
        ]

        self.assertIn(self.published_event.id, returned_ids)
        self.assertIn(second_event.id, returned_ids)


    def test_available_filter_includes_events_with_capacity(self):
        self.published_event.capacity = 10
        self.published_event.save()

        response = self.client.get(
            "/api/events/",
            {"available": "true"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(self.published_event.id, returned_ids)

    def test_available_filter_excludes_full_events(self):
        self.published_event.capacity = 1
        self.published_event.save()

        Registration.objects.create(
            student=self.student,
            event=self.published_event,
            status=Registration.Status.REGISTERED,
        )

        response = self.client.get(
            "/api/events/",
            {"available": "true"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertNotIn(self.published_event.id, returned_ids)

    def test_registered_filter_includes_registered_and_waitlisted(self):
        Registration.objects.create(
            student=self.student,
            event=self.published_event,
            status=Registration.Status.WAITLISTED,
        )

        self.client.force_authenticate(user=self.student)

        response = self.client.get(
            "/api/events/",
            {"registered": "true"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [
            item["id"] for item in response.data["results"]
        ]

        self.assertIn(self.published_event.id, returned_ids)

    def test_registered_filter_returns_empty_for_anonymous_user(self):
        response = self.client.get(
            "/api/events/",
            {"registered": "true"},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["results"], [])
