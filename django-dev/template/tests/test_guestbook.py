"""Django gives every test an empty database, made by the migrations."""
from django.test import Client, SimpleTestCase, TestCase

from guestbook.forms import MessageForm
from guestbook.models import Message


class Rules(SimpleTestCase):
    """The rules alone, without a database."""

    def test_what_is_refused(self):
        for name, message in (("", "Hello"), ("Ana", "  \n "), ("a" * 51, "Hello"), ("Ana", "a" * 281)):
            with self.subTest(name=name, message=message):
                self.assertFalse(MessageForm({"name": name, "message": message}).is_valid())

    def test_letters_count_and_not_bytes(self):
        self.assertTrue(MessageForm({"name": "Ana", "message": "ž" * 280}).is_valid())


class Page(TestCase):

    def test_the_newest_message_is_first(self):
        for message in ("First", "It's the second; -- 🙂"):
            answer = self.client.post("/", {"name": "Žiga", "message": message})
            self.assertRedirects(answer, "/")
        entries = self.client.get("/").context["entries"]
        self.assertEqual([entry.message for entry in entries], ["It's the second; -- 🙂", "First"])

    def test_a_refused_message_stays_in_the_form(self):
        answer = self.client.post("/", {"name": "", "message": "Still here"})
        self.assertContains(answer, "Still here", status_code=422)
        self.assertFalse(Message.objects.exists())

    def test_a_form_without_the_token_is_refused(self):
        answer = Client(enforce_csrf_checks=True).post("/", {"name": "Ana", "message": "Hello"})
        self.assertEqual(answer.status_code, 403)
