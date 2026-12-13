from django.contrib import admin
from django.urls import path

from guestbook import views

urlpatterns = [
    path("", views.page, name="guestbook"),
    path("admin/", admin.site.urls),
]
