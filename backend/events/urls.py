
from django.urls import path

from .views import (
    EventListView,
    EventDetailView,
    EventCreateView,
    EventUpdateView,
    EventDeleteView,
    MyEventListView,
    EventPublishView,
    EventCancelView,
)

urlpatterns = [
    path("", EventListView.as_view(), name="event-list"),
    path("create/", EventCreateView.as_view(), name="event-create"),
    path("my/", MyEventListView.as_view(), name="my-events"),
    path("<int:pk>/publish/", EventPublishView.as_view(), name="event-publish"),
    path("<int:pk>/update/", EventUpdateView.as_view(), name="event-update"),
    path("<int:pk>/delete/", EventDeleteView.as_view(), name="event-delete"),
    path("<int:pk>/", EventDetailView.as_view(), name="event-detail"),
    path("<int:pk>/cancel/", EventCancelView.as_view(), name="event-cancel"),
]
