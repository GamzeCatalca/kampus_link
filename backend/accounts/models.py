
from django.contrib.auth.models import AbstractUser
from django.db import models

from universities.models import University


class User(AbstractUser):

    class Role(models.TextChoices):
        STUDENT = "STUDENT", "Student"
        CLUB_REP = "CLUB_REP", "Club Representative"
        ADMIN = "ADMIN", "Admin"

    university = models.ForeignKey(
        University,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="users",
    )

    accepted_terms = models.BooleanField(default=False)

    read_kvkk_notice = models.BooleanField(default=False)

    marketing_consent = models.BooleanField(default=False)
    email_verified = models.BooleanField(default=False)

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.STUDENT,
    )

    def __str__(self):
        return f"{self.username} ({self.role})"
