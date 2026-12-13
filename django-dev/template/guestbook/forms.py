from django import forms

from .models import Message


class MessageForm(forms.ModelForm):
    """The rules are those of the model: both fields, and no longer than it says."""

    template_name = "guestbook/form.html"

    class Meta:
        model = Message
        fields = ("name", "message")
