
from rest_framework import serializers
from drf_spectacular.utils import extend_schema_field

from accounts.models import User
from .models import Conversation, Message


class StudentSearchSerializer(serializers.ModelSerializer):
    university_id = serializers.IntegerField(read_only=True)
    university_name = serializers.CharField(
        source="university.name",
        read_only=True,
        default=None,
    )

    class Meta:
        model = User
        fields = [
            "id",
            "username",
            "first_name",
            "last_name",
            "role",
            "university_id",
            "university_name",
        ]


class MessageSerializer(serializers.ModelSerializer):
    sender_name = serializers.SerializerMethodField()

    class Meta:
        model = Message
        fields = [
            "id",
            "conversation",
            "sender",
            "sender_name",
            "content",
            "created_at",
            "is_read",
        ]
        read_only_fields = [
            "id",
            "conversation",
            "sender",
            "sender_name",
            "created_at",
            "is_read",
        ]

    def validate_content(self, value):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                "Message cannot be empty."
            )

        if len(value) > 5000:
            raise serializers.ValidationError(
                "Message cannot exceed 5000 characters."
            )

        return value

    @extend_schema_field(serializers.CharField())
    def get_sender_name(self, obj):
        full_name = f"{obj.sender.first_name} {obj.sender.last_name}".strip()
        return full_name or obj.sender.username


class ConversationSerializer(serializers.ModelSerializer):
    other_user = serializers.SerializerMethodField()
    last_message = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()

    class Meta:
        model = Conversation
        fields = [
            "id",
            "other_user",
            "last_message",
            "unread_count",
            "created_at",
            "updated_at",
        ]

    @extend_schema_field(StudentSearchSerializer)
    def get_other_user(self, obj):
        request = self.context["request"]
        user = request.user

        other = (
            obj.participant_two
            if obj.participant_one_id == user.id
            else obj.participant_one
        )

        return StudentSearchSerializer(other).data

    @extend_schema_field(MessageSerializer(allow_null=True))
    def get_last_message(self, obj):
        message = obj.messages.order_by("-created_at").first()

        if not message:
            return None

        return MessageSerializer(message).data

    @extend_schema_field(serializers.IntegerField())
    def get_unread_count(self, obj):
        request = self.context["request"]

        return obj.messages.filter(
            is_read=False
        ).exclude(
            sender=request.user
        ).count()
