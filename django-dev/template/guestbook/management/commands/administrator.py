import os

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand


class Command(BaseCommand):
    help = "Makes the user ADMIN_USER with the password ADMIN_PASSWORD, if there is none of that name."

    def handle(self, *_, **__):
        name = os.environ["ADMIN_USER"]
        users = get_user_model().objects
        if not users.filter(username=name).exists():
            users.create_superuser(name, password=os.environ["ADMIN_PASSWORD"])
            self.stdout.write(f"Made the administrator {name}.")
