from rest_framework import generics, status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from django.core import signing
from django.http import HttpResponse

from drf_spectacular.utils import extend_schema
from rest_framework_simplejwt.views import TokenObtainPairView

from .models import User
from .serializers import (
    RegisterSerializer,
    ProfileSerializer,
    EmailTokenObtainPairSerializer,
)
from .email_utils import EMAIL_VERIFICATION_SALT, send_verification_email


class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        try:
            email_sent = bool(send_verification_email(user))
        except Exception:
            email_sent = False

        return Response(
            {
                "detail": (
                    "Registration successful. "
                    "Please verify your email before logging in."
                ),
                "email_sent": email_sent,
            },
            status=status.HTTP_201_CREATED,
        )


class EmailLoginView(TokenObtainPairView):
    serializer_class = EmailTokenObtainPairSerializer
    permission_classes = [AllowAny]


class ProfileView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(responses=ProfileSerializer)
    def get(self, request):
        user = request.user

        return Response({
            "id": user.id,
            "username": user.username,
            "email": user.email,
            "first_name": user.first_name,
            "last_name": user.last_name,
            "role": user.role,
        })

class ResendVerificationEmailView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        email = request.data.get("email", "")

        if not isinstance(email, str) or not email.strip():
            return Response(
                {"detail": "A valid email address is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        user = User.objects.filter(
            email__iexact=email.strip()
        ).first()

        # Kullanıcı varlığı hakkında bilgi vermemek için
        # her durumda aynı başarılı yanıtı döndür.
        if user and not user.email_verified and user.is_active:
            try:
                send_verification_email(user)
            except Exception:
                return Response(
                    {
                        "detail": (
                            "The verification email could not be sent. "
                            "Please try again later."
                        )
                    },
                    status=status.HTTP_503_SERVICE_UNAVAILABLE,
                )

        return Response(
            {
                "detail": (
                    "If the account requires verification, "
                    "a verification email has been sent."
                )
            },
            status=status.HTTP_200_OK,
        )


class VerifyEmailView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        token = request.query_params.get("token", "")

        if not token:
            return HttpResponse(
                "Doğrulama bağlantısı geçersiz.",
                status=400,
                content_type="text/plain; charset=utf-8",
            )

        try:
            payload = signing.loads(
                token,
                salt=EMAIL_VERIFICATION_SALT,
                max_age=60 * 60 * 24,
            )

            user = User.objects.get(
                pk=payload["user_id"],
                email__iexact=payload["email"],
            )

        except signing.SignatureExpired:
            return HttpResponse(
                "Doğrulama bağlantısının süresi dolmuş. Yeni bir bağlantı isteyebilirsin.",
                status=400,
                content_type="text/plain; charset=utf-8",
            )

        except (
            signing.BadSignature,
            KeyError,
            TypeError,
            ValueError,
            User.DoesNotExist,
        ):
            return HttpResponse(
                "Doğrulama bağlantısı geçersiz.",
                status=400,
                content_type="text/plain; charset=utf-8",
            )

        if not user.email_verified:
            user.email_verified = True
            user.save(update_fields=["email_verified"])

        return HttpResponse(
            """
            <!DOCTYPE html>
            <html lang="tr">
            <head>
                <meta charset="UTF-8">
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <title>KampusLink - E-posta Doğrulandı</title>
            </head>
            <body style="font-family:Arial,sans-serif;text-align:center;padding:50px;">
                <h1>E-posta adresin doğrulandı!</h1>
                <p>KampusLink hesabın artık e-posta doğrulamasını tamamladı.</p>
                <p>Uygulamaya dönerek giriş yapabilirsin.</p>
            </body>
            </html>
            """,
            content_type="text/html; charset=utf-8",
        )

