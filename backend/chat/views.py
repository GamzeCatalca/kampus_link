
from django.db.models import Q
from django.shortcuts import get_object_or_404

from rest_framework import generics, serializers, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from drf_spectacular.utils import extend_schema, inline_serializer

from accounts.models import User

from .models import Conversation, Message
from .permissions import IsStudent
from .serializers import (
    StudentSearchSerializer,
    ConversationSerializer,
    MessageSerializer,
)


class StudentSearchView(generics.ListAPIView):
    serializer_class = StudentSearchSerializer
    permission_classes = [IsAuthenticated, IsStudent]

    def get_queryset(self):
        query = self.request.query_params.get("q", "").strip()

        queryset = User.objects.filter(
            role=User.Role.STUDENT,
            is_active=True,
        ).exclude(
            id=self.request.user.id,
        ).select_related("university")

        if query:
            queryset = queryset.filter(
                Q(username__icontains=query)
                | Q(first_name__icontains=query)
                | Q(last_name__icontains=query)
            )

        return queryset.order_by("first_name", "last_name")


class ConversationListCreateView(APIView):
    permission_classes = [IsAuthenticated, IsStudent]

    @extend_schema(
        responses=ConversationSerializer(many=True),
    )
    def get(self, request):
        conversations = Conversation.objects.filter(
            Q(participant_one=request.user)
            | Q(participant_two=request.user)
        ).select_related(
            "participant_one",
            "participant_two",
        ).prefetch_related(
            "messages__sender",
        ).order_by("-updated_at")

        serializer = ConversationSerializer(
            conversations,
            many=True,
            context={"request": request},
        )

        return Response(serializer.data)

    @extend_schema(
        request=inline_serializer(
            name="ConversationCreateRequest",
            fields={
                "student_id": serializers.IntegerField(),
            },
        ),
        responses={
            200: ConversationSerializer,
            201: ConversationSerializer,
        },
    )
    def post(self, request):
        student_id = request.data.get("student_id")

        if not student_id:
            return Response(
                {"detail": "student_id is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            student_id = int(student_id)
        except (TypeError, ValueError):
            return Response(
                {"detail": "Invalid student_id."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if student_id == request.user.id:
            return Response(
                {
                    "detail": (
                        "You cannot start a conversation with yourself."
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        other_student = get_object_or_404(
            User,
            id=student_id,
            role=User.Role.STUDENT,
            is_active=True,
        )

        participant_one_id = min(
            request.user.id,
            other_student.id,
        )
        participant_two_id = max(
            request.user.id,
            other_student.id,
        )

        conversation, created = Conversation.objects.get_or_create(
            participant_one_id=participant_one_id,
            participant_two_id=participant_two_id,
        )

        serializer = ConversationSerializer(
            conversation,
            context={"request": request},
        )

        return Response(
            serializer.data,
            status=(
                status.HTTP_201_CREATED
                if created
                else status.HTTP_200_OK
            ),
        )


class ConversationMessageView(APIView):
    permission_classes = [IsAuthenticated, IsStudent]

    def get_conversation(self, request, conversation_id):
        return get_object_or_404(
            Conversation.objects.filter(
                Q(participant_one=request.user)
                | Q(participant_two=request.user)
            ),
            id=conversation_id,
        )

    @extend_schema(
        responses=MessageSerializer(many=True),
    )
    def get(self, request, conversation_id):
        conversation = self.get_conversation(
            request,
            conversation_id,
        )

        conversation.messages.filter(
            is_read=False,
        ).exclude(
            sender=request.user,
        ).update(
            is_read=True,
        )

        messages = conversation.messages.select_related(
            "sender",
        ).all()

        serializer = MessageSerializer(
            messages,
            many=True,
        )

        return Response(serializer.data)

    @extend_schema(
        request=inline_serializer(
            name="MessageCreateRequest",
            fields={
                "content": serializers.CharField(max_length=5000),
            },
        ),
        responses={
            201: MessageSerializer,
        },
    )
    def post(self, request, conversation_id):
        conversation = self.get_conversation(
            request,
            conversation_id,
        )

        serializer = MessageSerializer(
            data=request.data,
        )

        serializer.is_valid(raise_exception=True)

        message = serializer.save(
            conversation=conversation,
            sender=request.user,
        )

        conversation.save(update_fields=["updated_at"])

        return Response(
            MessageSerializer(message).data,
            status=status.HTTP_201_CREATED,
        )
