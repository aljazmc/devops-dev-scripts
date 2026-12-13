from django.db import models


class Message(models.Model):
    name = models.CharField(max_length=50)
    message = models.TextField(max_length=280)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ("-id",)

    def __str__(self):
        return f"{self.name}: {self.message[:40]}"
