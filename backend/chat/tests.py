
from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework.test import APIClient

from universities.models import University
from .models import Conversation, Message


User = get_user_model()


class ChatAPITestCase(TestCase):

    @classmethod
    def setUpTestData(cls):
        cls.university = University.objects.create(
            name="Chat Test University",
        )

        cls.student_one = User.objects.create_user(
            username="chat_student_1",
            email="student1@test.com",
            password="TestPassword123!",
            role=User.Role.STUDENT,
            university=cls.university,
            is_active=True,
        )

        cls.student_two = User.objects.create_user(
            username="chat_student_2",
            email="student2@test.com",
            password="TestPassword123!",
            role=User.Role.STUDENT,
            university=cls.university,
            is_active=True,
        )

        cls.club_rep = User.objects.create_user(
            username="chat_club_rep",
            email="clubrep@test.com",
            password="TestPassword123!",
            role=User.Role.CLUB_REP,
            university=cls.university,
            is_active=True,
        )

        cls.conversation = Conversation.objects.create(
            participant_one=cls.student_one,
            participant_two=cls.student_two,
        )

    def setUp(self):
        self.client = APIClient()

    def authenticate(self, user):
        self.client.force_authenticate(user=user)

    def test_student_can_search_other_students(self):
        self.authenticate(self.student_one)

        response = self.client.get(
            "/api/chat/students/"
        )

        self.assertEqual(response.status_code, 200)

        returned_ids = [
            student["id"]
            for student in response.data
        ]

        self.assertIn(self.student_two.id, returned_ids)
        self.assertNotIn(self.student_one.id, returned_ids)
        self.assertNotIn(self.club_rep.id, returned_ids)

    def test_student_search_supports_query(self):
        self.authenticate(self.student_one)

        response = self.client.get(
            "/api/chat/students/",
            {"q": "chat_student_2"},
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(
            response.data[0]["id"],
            self.student_two.id,
        )

    def test_student_can_list_own_conversations(self):
        self.authenticate(self.student_one)

        response = self.client.get(
            "/api/chat/conversations/"
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(
            response.data[0]["id"],
            self.conversation.id,
        )

    def test_student_can_create_conversation(self):
        self.authenticate(self.student_one)

        response = self.client.post(
            "/api/chat/conversations/",
            {"student_id": self.student_two.id},
            format="json",
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            Conversation.objects.count(),
            1,
        )

    def test_student_cannot_create_conversation_with_self(self):
        self.authenticate(self.student_one)

        response = self.client.post(
            "/api/chat/conversations/",
            {"student_id": self.student_one.id},
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_student_can_send_message(self):
        self.authenticate(self.student_one)

        response = self.client.post(
            f"/api/chat/conversations/{self.conversation.id}/messages/",
            {"content": "Hello, this is a test message."},
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(Message.objects.count(), 1)
        self.assertEqual(
            response.data["sender"],
            self.student_one.id,
        )

    def test_empty_message_is_rejected(self):
        self.authenticate(self.student_one)

        response = self.client.post(
            f"/api/chat/conversations/{self.conversation.id}/messages/",
            {"content": "   "},
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_message_over_5000_characters_is_rejected(self):
        self.authenticate(self.student_one)

        response = self.client.post(
            f"/api/chat/conversations/{self.conversation.id}/messages/",
            {"content": "a" * 5001},
            format="json",
        )

        self.assertEqual(response.status_code, 400)

    def test_student_can_read_messages(self):
        Message.objects.create(
            conversation=self.conversation,
            sender=self.student_one,
            content="Test message",
        )

        self.authenticate(self.student_two)

        response = self.client.get(
            f"/api/chat/conversations/{self.conversation.id}/messages/"
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.data), 1)

    def test_reading_messages_marks_them_as_read(self):
        message = Message.objects.create(
            conversation=self.conversation,
            sender=self.student_one,
            content="Unread message",
        )

        self.authenticate(self.student_two)

        response = self.client.get(
            f"/api/chat/conversations/{self.conversation.id}/messages/"
        )

        self.assertEqual(response.status_code, 200)

        message.refresh_from_db()
        self.assertTrue(message.is_read)

    def test_student_cannot_access_another_conversation(self):
        another_student = User.objects.create_user(
            username="chat_student_3",
            email="student3@test.com",
            password="TestPassword123!",
            role=User.Role.STUDENT,
            university=self.university,
            is_active=True,
        )

        another_conversation = Conversation.objects.create(
            participant_one=self.student_one,
            participant_two=another_student,
        )

        self.authenticate(self.student_two)

        response = self.client.get(
            f"/api/chat/conversations/{another_conversation.id}/messages/"
        )

        self.assertEqual(response.status_code, 404)

    def test_non_student_cannot_use_chat(self):
        self.authenticate(self.club_rep)

        response = self.client.get(
            "/api/chat/conversations/"
        )

        self.assertEqual(response.status_code, 403)

    def test_unauthenticated_user_cannot_use_chat(self):
        response = self.client.get(
            "/api/chat/conversations/"
        )

        self.assertEqual(response.status_code, 401)
