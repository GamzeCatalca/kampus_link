
from django.urls import path

from .views import (
    ClubListView,
    ClubDetailView,
    ClubCreateView,
    MyClubApplicationsView,
    PendingClubListView,
    ClubReviewView,
)


urlpatterns = [
    path("", ClubListView.as_view(), name="club-list"),
    path("create/", ClubCreateView.as_view(), name="club-create"),
    path("my/", MyClubApplicationsView.as_view(), name="my-club-applications"),
    path("pending/", PendingClubListView.as_view(), name="pending-clubs"),
    path("<int:pk>/review/", ClubReviewView.as_view(), name="club-review"),
    path("<int:pk>/", ClubDetailView.as_view(), name="club-detail"),
]
