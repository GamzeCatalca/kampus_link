
from rest_framework.permissions import BasePermission


class IsStudent(BasePermission):
    message = "Only student accounts can use the chat."

    def has_permission(self, request, view):
        return (
            request.user
            and request.user.is_authenticated
            and request.user.is_active
            and request.user.role == "STUDENT"
        )
