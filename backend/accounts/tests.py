
from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from clubs.models import Club
from universities.models import University

User = get_user_model()


class AccountAPITests(APITestCase):

    def setUp(self):
        self.university = University.objects.create(
            name="Beykoz University"
        )

        self.register_data = {
            "email": "student@example.com",
            "first_name": "Test",
            "last_name": "Student",
            "password": "StrongPass123!",
            "role": "STUDENT",
            "university": self.university.id,
            "accepted_terms": True,
            "read_kvkk_notice": True,
            "marketing_consent": False,
        }

    def test_user_can_register(self):
        response = self.client.post(
            "/api/auth/register/",
            self.register_data,
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        user = User.objects.get(email="student@example.com")

        self.assertTrue(user.check_password("StrongPass123!"))
        self.assertEqual(user.role, User.Role.STUDENT)
        self.assertEqual(user.username, "student")
        self.assertEqual(user.university, self.university)
        self.assertTrue(user.accepted_terms)
        self.assertTrue(user.read_kvkk_notice)
        self.assertFalse(user.marketing_consent)

    def test_club_rep_registration_creates_pending_application(self):
        data = {
            **self.register_data,
            "email": "representative@example.com",
            "role": "CLUB_REP",
            "club_name": "Software Club",
            "club_category": "Technology",
            "representative_role": "President",
            "verification_note": "Club establishment application.",
            "verification_document_ref": "document-123",
        }

        response = self.client.post(
            "/api/auth/register/",
            data,
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        user = User.objects.get(email="representative@example.com")

        club = Club.objects.get(
            representative=user,
            name="Software Club",
        )

        self.assertEqual(user.role, User.Role.CLUB_REP)
        self.assertEqual(user.university, self.university)
        self.assertEqual(club.university, self.university)
        self.assertEqual(club.category, "Technology")
        self.assertEqual(club.representative_role, "President")
        self.assertEqual(club.verification_note, "Club establishment application.")
        self.assertEqual(
            club.verification_document_ref,
            "document-123",
        )
        self.assertEqual(club.status, Club.Status.PENDING)

    def test_duplicate_club_application_is_rejected(self):
        Club.objects.create(
            university=self.university,
            name="Software Club",
        )

        data = {
            **self.register_data,
            "email": "another@example.com",
            "role": "CLUB_REP",
            "club_name": "Software Club",
            "club_category": "Technology",
            "representative_role": "President",
        }

        response = self.client.post(
            "/api/auth/register/",
            data,
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

        self.assertFalse(
            User.objects.filter(email="another@example.com").exists()
        )

    def test_admin_role_cannot_be_selected_during_registration(self):
        data = {
            **self.register_data,
            "role": "ADMIN",
        }

        response = self.client.post(
            "/api/auth/register/",
            data,
            format="json",
        )

        self.assertEqual(
            response.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

    def test_user_can_login_with_email(self):
        User.objects.create_user(
            username="test_student",
            email="student@example.com",
            password="StrongPass123!",
        )

        response = self.client.post(
            "/api/auth/login/",
            {
                "email": "student@example.com",
                "password": "StrongPass123!",
            },
            format="json",
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("access", response.data)
        self.assertIn("refresh", response.data)

    def test_profile_requires_authentication(self):
        response = self.client.get("/api/auth/profile/")

        self.assertEqual(
            response.status_code,
            status.HTTP_401_UNAUTHORIZED,
        )

    def test_authenticated_user_can_view_profile(self):
        user = User.objects.create_user(
            username="profile_student",
            email="profile@example.com",
            password="StrongPass123!",
        )

        self.client.force_authenticate(user=user)

        response = self.client.get("/api/auth/profile/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["username"], "profile_student")
        self.assertEqual(response.data["email"], "profile@example.com")
        self.assertEqual(response.data["role"], User.Role.STUDENT)
