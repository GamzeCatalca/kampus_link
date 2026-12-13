
from urllib.parse import urlencode

from django.conf import settings
from django.core.mail import send_mail
from django.core.signing import dumps
from django.urls import reverse


EMAIL_VERIFICATION_SALT = "accounts.email_verification"


def send_verification_email(user):
    token = dumps(
        {
            "user_id": user.pk,
            "email": user.email,
        },
        salt=EMAIL_VERIFICATION_SALT,
    )

    verification_path = reverse("verify-email")
    query_string = urlencode({"token": token})

    verification_url = (
        f"{settings.SITE_URL}{verification_path}?{query_string}"
    )

    subject = "KampusLink - E-posta Adresini Doğrula"

    message = (
        f"Merhaba {user.first_name or user.username},\n\n"
        "KampusLink hesabını aktifleştirmek için aşağıdaki bağlantıya tıkla:\n\n"
        f"{verification_url}\n\n"
        "Bu bağlantı 24 saat geçerlidir.\n\n"
        "Bu kaydı sen oluşturmadıysan bu e-postayı dikkate almayabilirsin.\n\n"
        "KampusLink Ekibi"
    )

    html_message = f"""
    <div style="font-family: Arial, sans-serif; max-width: 600px;">
        <h2>KampusLink'e Hoş Geldin!</h2>
        <p>Hesabını aktifleştirmek için aşağıdaki bağlantıya tıkla.</p>
        <p>
            <a href="{verification_url}"
               style="display:inline-block;padding:12px 20px;
               background-color:#3157D5;color:white;
               text-decoration:none;border-radius:8px;">
                E-posta Adresimi Doğrula
            </a>
        </p>
        <p>Bu bağlantı 24 saat geçerlidir.</p>
        <p>Bu kaydı sen oluşturmadıysan bu e-postayı dikkate almayabilirsin.</p>
        <p>KampusLink Ekibi</p>
    </div>
    """

    return send_mail(
        subject=subject,
        message=message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[user.email],
        html_message=html_message,
        fail_silently=False,
    )
