
import re

from django.db import transaction
from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken

from .models import User
from clubs.models import Club
from universities.models import University


class RegisterSerializer(serializers.ModelSerializer):

    password = serializers.CharField(
        write_only=True,
        min_length=8,
        style={"input_type": "password"},
    )

    university = serializers.PrimaryKeyRelatedField(
        queryset=University.objects.filter(is_active=True),
        required=True,
    )

    role = serializers.ChoiceField(
        choices=[
            (User.Role.STUDENT, "Student"),
            (User.Role.CLUB_REP, "Club Representative"),
        ],
        default=User.Role.STUDENT,
    )

    club_name = serializers.CharField(
        required=False,
        write_only=True,
        max_length=150,
    )

    club_category = serializers.CharField(
        required=False,
        write_only=True,
        max_length=100,
    )

    representative_role = serializers.CharField(
        required=False,
        write_only=True,
        max_length=100,
    )

    verification_note = serializers.CharField(
        required=False,
        allow_blank=True,
        write_only=True,
    )

    verification_document_ref = serializers.CharField(
        required=False,
        allow_blank=True,
        write_only=True,
        max_length=500,
    )

    accepted_terms = serializers.BooleanField(required=True)

    read_kvkk_notice = serializers.BooleanField(required=True)

    marketing_consent = serializers.BooleanField(
        required=False,
        default=False,
    )

    class Meta:
        model = User
        fields = (
            "id",
            "username",
            "email",
            "first_name",
            "last_name",
            "password",
            "role",
            "university",
            "accepted_terms",
            "read_kvkk_notice",
            "marketing_consent",
            "club_name",
            "club_category",
            "representative_role",
            "verification_note",
            "verification_document_ref",
        )
        read_only_fields = ("id", "username")

    def validate_email(self, value):
        value = value.strip().lower()

        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(
                "This email address is already registered."
            )

        return value

    def validate_password(self, value):
        if not re.search(r"[A-Z]", value):
            raise serializers.ValidationError(
                "Password must contain at least one uppercase letter."
            )

        if not re.search(r"\d", value):
            raise serializers.ValidationError(
                "Password must contain at least one digit."
            )

        return value

    def validate(self, attrs):
        if not attrs.get("accepted_terms"):
            raise serializers.ValidationError({
                "accepted_terms": "You must accept the terms."
            })

        if not attrs.get("read_kvkk_notice"):
            raise serializers.ValidationError({
                "read_kvkk_notice": "You must acknowledge the KVKK notice."
            })

        if attrs["role"] == User.Role.CLUB_REP:
            required_fields = (
                "club_name",
                "club_category",
                "representative_role",
            )

            errors = {}

            for field in required_fields:
                if not attrs.get(field, "").strip():
                    errors[field] = "This field is required."

            if errors:
                raise serializers.ValidationError(errors)

            existing_club = Club.objects.filter(
                university=attrs["university"],
                name__iexact=attrs["club_name"].strip(),
            ).exists()

            if existing_club:
                raise serializers.ValidationError({
                    "club_name": (
                        "A club with this name already exists "
                        "at this university."
                    )
                })

        return attrs

    @transaction.atomic
    def create(self, validated_data):
        password = validated_data.pop("password")
        email = validated_data["email"]

        role = validated_data["role"]

        club_name = validated_data.pop("club_name", "").strip()
        club_category = validated_data.pop("club_category", "").strip()
        representative_role = validated_data.pop(
            "representative_role", ""
        ).strip()

        verification_note = validated_data.pop(
            "verification_note", ""
        )

        verification_document_ref = validated_data.pop(
            "verification_document_ref", ""
        )

        username_base = re.sub(
            r"[^a-zA-Z0-9_.-]",
            "",
            email.split("@")[0],
        ) or "user"

        username = username_base
        counter = 1

        while User.objects.filter(username=username).exists():
            username = f"{username_base}{counter}"
            counter += 1

        user = User(
            username=username,
            **validated_data,
        )

        user.set_password(password)
        user.save()

        if role == User.Role.CLUB_REP:
            Club.objects.create(
                university=user.university,
                name=club_name,
                category=club_category,
                representative_role=representative_role,
                verification_note=verification_note,
                verification_document_ref=verification_document_ref,
                representative=user,
                status=Club.Status.PENDING,
            )

        return user


class EmailTokenObtainPairSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        email = attrs["email"].strip()
        password = attrs["password"]

        user = User.objects.filter(email__iexact=email).first()

        if (
            not user
            or not user.check_password(password)
            or not user.is_active
        ):
            raise serializers.ValidationError(
                "Invalid email address or password."
            )

        if not user.email_verified:
            raise serializers.ValidationError(
                "Please verify your email before logging in."
            )

        refresh = RefreshToken.for_user(user)

        return {
            "refresh": str(refresh),
            "access": str(refresh.access_token),
        }


class ProfileSerializer(serializers.Serializer):
    id = serializers.IntegerField()
    username = serializers.CharField()
    email = serializers.EmailField(allow_blank=True)
    first_name = serializers.CharField(allow_blank=True)
    last_name = serializers.CharField(allow_blank=True)
    role = serializers.CharField()
