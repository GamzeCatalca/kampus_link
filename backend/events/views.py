
from django.db.models import Count, Q, Exists, OuterRef, F

from rest_framework import generics, status
from rest_framework.filters import SearchFilter, OrderingFilter
from rest_framework.pagination import PageNumberPagination
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Event
from .serializers import EventSerializer, EventCreateSerializer
from .permissions import CanCreateEvent, CanManageEvent
from registrations.models import Registration


class EventPagination(PageNumberPagination):
    page_size = 10
    page_size_query_param = "page_size"
    max_page_size = 50


class EventListView(generics.ListAPIView):
    serializer_class = EventSerializer
    permission_classes = [AllowAny]
    filter_backends = [SearchFilter, OrderingFilter]

    search_fields = [
        "title",
        "description",
        "location",
        "club__name",
    ]

    ordering_fields = [
        "start_datetime",
        "title",
    ]

    ordering = ["start_datetime"]
    pagination_class = EventPagination

    def get_queryset(self):
        queryset = (
            Event.objects
            .filter(status=Event.Status.PUBLISHED)
            .select_related("club", "club__university")
        )

        university_id = self.request.query_params.get("university")
        club_id = self.request.query_params.get("club")
        category = self.request.query_params.get("category")

        if university_id:
            queryset = queryset.filter(club__university_id=university_id)

        if club_id:
            queryset = queryset.filter(club_id=club_id)

        if category:
            if category not in Event.Category.values:
                return queryset.none()
            queryset = queryset.filter(category=category)

        available = self.request.query_params.get("available")

        if available in ("true", "false"):
            queryset = queryset.annotate(
                registered_count=Count(
                    "registrations",
                    filter=Q(
                        registrations__status=Registration.Status.REGISTERED
                    ),
                )
            )

            if available == "true":
                queryset = queryset.filter(
                    Q(capacity__isnull=True)
                    | Q(registered_count__lt=F("capacity"))
                )
            else:
                queryset = queryset.filter(
                    capacity__isnull=False,
                    registered_count__gte=F("capacity"),
                )

        registered = self.request.query_params.get("registered")

        if registered in ("true", "false"):
            if not (
                self.request.user.is_authenticated
                and getattr(self.request.user, "role", None) == "STUDENT"
            ):
                if registered == "true":
                    return queryset.none()
            else:
                user_registrations = Registration.objects.filter(
                    event_id=OuterRef("pk"),
                    student=self.request.user,
                    status__in=[
                        Registration.Status.REGISTERED,
                        Registration.Status.WAITLISTED,
                    ],
                )

                queryset = queryset.annotate(
                    has_user_registration=Exists(user_registrations)
                )

                queryset = queryset.filter(
                    has_user_registration=(registered == "true")
                )

        return queryset


class EventDetailView(generics.RetrieveAPIView):
    serializer_class = EventSerializer
    permission_classes = [AllowAny]

    queryset = (
        Event.objects
        .filter(status=Event.Status.PUBLISHED)
        .select_related("club", "club__university")
    )


class EventCreateView(generics.CreateAPIView):
    serializer_class = EventCreateSerializer
    permission_classes = [CanCreateEvent]


class MyEventListView(generics.ListAPIView):
    serializer_class = EventSerializer
    permission_classes = [IsAuthenticated]
    pagination_class = EventPagination

    def get_queryset(self):
        user = self.request.user

        queryset = Event.objects.select_related(
            "club",
            "club__university",
        )

        if user.role == "ADMIN":
            return queryset.order_by("-created_at")

        if user.role == "CLUB_REP":
            return queryset.filter(
                club__representative=user
            ).order_by("-created_at")

        return queryset.none()


class EventUpdateView(generics.UpdateAPIView):
    serializer_class = EventCreateSerializer
    permission_classes = [CanManageEvent]
    queryset = Event.objects.select_related("club")


class EventDeleteView(generics.DestroyAPIView):
    permission_classes = [CanManageEvent]
    serializer_class = EventSerializer
    queryset = Event.objects.select_related("club")


class EventPublishView(APIView):
    permission_classes = [CanManageEvent]

    def post(self, request, pk):
        try:
            event = Event.objects.select_related("club").get(pk=pk)
        except Event.DoesNotExist:
            return Response(
                {"detail": "Event not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        self.check_object_permissions(request, event)

        if event.status != Event.Status.DRAFT:
            return Response(
                {"detail": "Only draft events can be published."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if event.club.status != event.club.Status.APPROVED:
            return Response(
                {"detail": "Only events of approved clubs can be published."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        event.status = Event.Status.PUBLISHED
        event.save()

        return Response(
            EventSerializer(event, context={"request": request}).data,
            status=status.HTTP_200_OK,
        )


class EventCancelView(APIView):
    permission_classes = [CanManageEvent]

    def post(self, request, pk):
        try:
            event = Event.objects.select_related("club").get(pk=pk)
        except Event.DoesNotExist:
            return Response(
                {"detail": "Event not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        self.check_object_permissions(request, event)

        if event.status != Event.Status.PUBLISHED:
            return Response(
                {"detail": "Only published events can be cancelled."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        event.status = Event.Status.CANCELLED
        event.save()

        return Response(
            EventSerializer(event, context={"request": request}).data,
            status=status.HTTP_200_OK,
        )
