
from django.conf import settings
from django.db import models
from django.db.models import Q


class Conversation(models.Model):
    participant_one = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="conversations_as_one",
    )

    participant_two = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="conversations_as_two",
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-updated_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["participant_one", "participant_two"],
                name="unique_private_conversation",
            ),
            models.CheckConstraint(
                condition=Q(participant_one__lt=models.F("participant_two")),
                name="conversation_participants_ordered",
            ),
        ]

    def save(self, *args, **kwargs):
        if self.participant_one_id and self.participant_two_id:
            if self.participant_one_id > self.participant_two_id:
                (
                    self.participant_one_id,
                    self.participant_two_id,
                ) = (
                    self.participant_two_id,
                    self.participant_one_id,
                )

        super().save(*args, **kwargs)

    def __str__(self):
        return f"Conversation {self.pk}"


class Message(models.Model):
    conversation = models.ForeignKey(
        Conversation,
        on_delete=models.CASCADE,
        related_name="messages",
    )

    sender = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="sent_chat_messages",
    )

    content = models.TextField()

    created_at = models.DateTimeField(auto_now_add=True)
    is_read = models.BooleanField(default=False)

    class Meta:
        ordering = ["created_at"]

    def __str__(self):
        return f"Message {self.pk}"
