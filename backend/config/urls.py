from django.contrib import admin
from django.urls import path, include

from drf_spectacular.views import (
    SpectacularAPIView,
    SpectacularSwaggerView,
)


urlpatterns = [
    path('admin/', admin.site.urls),

    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),

    path(
        'api/docs/',
        SpectacularSwaggerView.as_view(url_name='schema'),
        name='swagger-ui',
    ),

    path('api/auth/', include('accounts.urls')),
    path('api/registrations/', include('registrations.urls')),
    path('api/events/', include('events.urls')),
    path('api/universities/', include('universities.urls')),
    path('api/clubs/', include('clubs.urls')),
    path('api/chat/', include('chat.urls')),
]