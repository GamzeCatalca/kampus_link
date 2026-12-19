
from django.urls import path

from .views import (
    StudentSearchView,
    ConversationListCreateView,
    ConversationMessageView,
)


urlpatterns = [
    path(
        "students/",
        StudentSearchView.as_view(),
        name="chat-students",
    ),
    path(
        "conversations/",
        ConversationListCreateView.as_view(),
        name="chat-conversations",
    ),
    path(
        "conversations/<int:conversation_id>/messages/",
        ConversationMessageView.as_view(),
        name="chat-messages",
    ),
]
