
from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from universities.models import University
from .models import Club

User = get_user_model()


class ClubAPITests(APITestCase):

    def setUp(self):
        self.university = University.objects.create(
            name="Club Test University",
        )

        self.student = User.objects.create_user(
            username="club_test_student",
            password="StrongPass123!",
            role=User.Role.STUDENT,
        )

        self.club_rep = User.objects.create_user(
            username="club_test_rep",
            password="StrongPass123!",
            role=User.Role.CLUB_REP,
        )
        self.admin = User.objects.create_user(
            username="club_test_admin",
            password="StrongPass123!",
            role=User.Role.ADMIN,
        )

        self.other_student = User.objects.create_user(
            username="other_club_student",
            password="StrongPass123!",
        )

    def test_student_cannot_apply_for_club(self):
        self.client.force_authenticate(user=self.student)

        response = self.client.post(
            "/api/clubs/create/",
            {
                "university": self.university.id,
                "name": "Test Software Club",
                "description": "A test club.",
            },
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_403_FORBIDDEN,
        )

        self.assertFalse(
            Club.objects.filter(name="Test Software Club").exists()
        )

    def test_club_rep_can_apply_for_club(self):
        self.client.force_authenticate(user=self.club_rep)

        response = self.client.post(
            "/api/clubs/create/",
            {
                "university": self.university.id,
                "name": "Test Software Club",
                "description": "A test club.",
            },
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_201_CREATED,
        )

        club = Club.objects.get(name="Test Software Club")

        self.assertEqual(club.status, Club.Status.PENDING)
        self.assertEqual(club.representative, self.club_rep)

    def test_pending_club_is_not_publicly_listed(self):
        pending_club = Club.objects.create(
            university=self.university,
            name="Pending Test Club",
            representative=self.student,
            status=Club.Status.PENDING,
        )

        response = self.client.get("/api/clubs/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [item["id"] for item in response.data]

        self.assertNotIn(pending_club.id, returned_ids)

    def test_user_sees_only_own_club_applications(self):
        own_club = Club.objects.create(
            university=self.university,
            name="Own Test Club",
            representative=self.student,
        )

        other_club = Club.objects.create(
            university=self.university,
            name="Other Test Club",
            representative=self.other_student,
        )

        self.client.force_authenticate(user=self.student)

        response = self.client.get("/api/clubs/my/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [item["id"] for item in response.data]

        self.assertIn(own_club.id, returned_ids)
        self.assertNotIn(other_club.id, returned_ids)
    def test_admin_can_list_pending_clubs(self):
        pending_club = Club.objects.create(
            university=self.university,
            name="Pending Admin Test Club",
            representative=self.club_rep,
            status=Club.Status.PENDING,
        )

        self.client.force_authenticate(user=self.admin)

        response = self.client.get("/api/clubs/pending/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        returned_ids = [item["id"] for item in response.data]
        self.assertIn(pending_club.id, returned_ids)

    def test_student_cannot_list_pending_clubs(self):
        self.client.force_authenticate(user=self.student)

        response = self.client.get("/api/clubs/pending/")

        self.assertEqual(
            response.status_code,
            status.HTTP_403_FORBIDDEN,
        )

    def test_admin_can_approve_pending_club(self):
        club = Club.objects.create(
            university=self.university,
            name="Club To Approve",
            representative=self.club_rep,
            status=Club.Status.PENDING,
        )

        self.client.force_authenticate(user=self.admin)

        response = self.client.patch(
            f"/api/clubs/{club.id}/review/",
            {"status": "APPROVED"},
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        club.refresh_from_db()
        self.assertEqual(club.status, Club.Status.APPROVED)

    def test_admin_can_reject_pending_club(self):
        club = Club.objects.create(
            university=self.university,
            name="Club To Reject",
            representative=self.club_rep,
            status=Club.Status.PENDING,
        )

        self.client.force_authenticate(user=self.admin)

        response = self.client.patch(
            f"/api/clubs/{club.id}/review/",
            {"status": "REJECTED"},
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        club.refresh_from_db()
        self.assertEqual(club.status, Club.Status.REJECTED)

    def test_student_cannot_review_club(self):
        club = Club.objects.create(
            university=self.university,
            name="Protected Pending Club",
            representative=self.club_rep,
            status=Club.Status.PENDING,
        )

        self.client.force_authenticate(user=self.student)

        response = self.client.patch(
            f"/api/clubs/{club.id}/review/",
            {"status": "APPROVED"},
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_403_FORBIDDEN,
        )

        club.refresh_from_db()
        self.assertEqual(club.status, Club.Status.PENDING)
