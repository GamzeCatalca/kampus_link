
from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from .views import (
    RegisterView,
    EmailLoginView,
    ProfileView,
    VerifyEmailView,
    ResendVerificationEmailView,
)


urlpatterns = [
    path("register/", RegisterView.as_view(), name="register"),
    path("login/", EmailLoginView.as_view(), name="login"),
    path("token/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    path("profile/", ProfileView.as_view(), name="profile"),
path("verify-email/", VerifyEmailView.as_view(), name="verify-email"),
path(
    "resend-verification/",
    ResendVerificationEmailView.as_view(),
    name="resend-verification",
),
]
