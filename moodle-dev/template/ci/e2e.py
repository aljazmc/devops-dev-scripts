"""Uses the website like a visitor, with a form and cookies: ci/e2e.py <address>

It knows nothing of the framework. It looks for a form with a line of text for the name and a box for
the message, sends what is hidden in it as well, and reads the page that comes back.
"""
import html
import html.parser
import http.cookiejar
import secrets
import sys
import time
import unittest
import urllib.error
import urllib.parse
import urllib.request

ADDRESS = sys.argv.pop(1).rstrip("/") if len(sys.argv) > 1 else "http://localhost:8000"

## nobody should get these: they tell how the website is made, or worse
PRIVATE = ["/.env", "/.git/config", "/VERSION", "/ci/app.sh", "/composer.json", "/composer.lock",
           "/../VERSION", "/%2e%2e/VERSION", "/vendor/autoload.php", "/requirements.txt"]


class Forms(html.parser.HTMLParser):
    """The form with a box for text, its fields, and the files that the page needs."""

    def __init__(self, page):
        super().__init__()
        self.reset_form("")
        self.found, self.files = None, []
        self.feed(page)

    def reset_form(self, action):
        self.action, self.fields, self.name, self.message = action, {}, None, None

    def handle_starttag(self, tag, attributes):
        values = dict(attributes)
        if tag == "form":
            self.reset_form(values.get("action") or "")
        elif tag in ("input", "textarea", "button") and values.get("name"):
            self.fields[values["name"]] = values.get("value") or ""
            if tag == "textarea":
                self.message = values["name"]
            elif tag == "input" and values.get("type", "text") == "text":
                self.name = self.name or values["name"]
        elif tag == "link" and values.get("rel") == "stylesheet":
            self.files.append(values["href"])
        elif tag in ("script", "img") and values.get("src"):
            self.files.append(values["src"])

    def handle_endtag(self, tag):
        if tag == "form" and self.message:
            self.found = (self.action, self.fields, self.name, self.message)


class Visitor:

    def __init__(self):
        self.browser = urllib.request.build_opener(
            urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))

    def open(self, path, fields=None):
        """The status, the headers and the text of a page, whatever the status is."""
        data = None if fields is None else urllib.parse.urlencode(fields).encode()
        request = urllib.request.Request(urllib.parse.urljoin(ADDRESS + "/", path), data)
        try:
            with self.browser.open(request, timeout=30) as answer:
                return answer.status, answer.headers, answer.read().decode()
        except urllib.error.HTTPError as answer:
            with answer:
                return answer.code, answer.headers, answer.read().decode(errors="replace")

    def write(self, message, name="Ana", hidden=True):
        """Fills in the form of the start page."""
        _, _, page = self.open("/")
        action, fields, name_field, message_field = Forms(page).found
        if not hidden:
            fields = {}
        return self.open(action, {**fields, name_field: name, message_field: message})


def wait():
    """Until the server has started. An answer with an error doesn't get better by waiting."""
    errors = 0
    for _ in range(60):
        try:
            status = Visitor().open("/")[0]
            if status == 200:
                return
            errors += 1
            if errors == 5:
                sys.exit(f"{ADDRESS} answers with {status}.")
        except OSError:
            pass
        time.sleep(1)
    sys.exit(f"{ADDRESS} doesn't answer in a minute.")


class Website(unittest.TestCase):

    def setUp(self):
        self.visitor = Visitor()
        self.mark = secrets.token_hex(8)  # finds the message of this test again

    def page(self):
        return self.visitor.open("/")[2]

    def test_the_start_page_says_what_is_deployed(self):
        status, headers, page = self.visitor.open("/")
        self.assertEqual(status, 200)
        self.assertIn("Deployed from", page)
        self.assertEqual(headers.get("X-Content-Type-Options"), "nosniff")
        self.assertIsNotNone(Forms(page).found, "there is no form for a message")

    def test_the_files_of_the_page_are_there(self):
        files = Forms(self.page()).files
        self.assertNotEqual(files, [], "the page has no design")
        for file in files:
            with self.subTest(file=file):
                self.assertEqual(self.visitor.open(file)[0], 200)

    def test_a_message_is_there_for_everyone(self):
        self.visitor.write(f"Hello {self.mark}", name="Žiga")
        for visitor in (self.visitor, Visitor()):
            page = visitor.open("/")[2]
            self.assertIn(f"Hello {self.mark}", page)
            self.assertIn("Žiga", html.unescape(page))

    def test_a_message_is_text_and_not_html(self):
        self.visitor.write(f"<script>alert(1)</script> {self.mark}", name="<b>Eve</b>")
        page = self.page()
        self.assertIn(self.mark, page)
        self.assertNotIn("<script>alert(1)", page)
        self.assertNotIn("<b>Eve", page)
        self.assertIn("<script>alert(1)</script>", html.unescape(page))

    def test_sql_in_a_message_is_text_too(self):
        self.visitor.write(f"'); DROP TABLE messages; -- {self.mark}")
        self.assertIn(self.mark, self.page())

    def test_an_empty_message_is_refused(self):
        before = self.page().count("<article")
        _, _, page = self.visitor.write("   ", name=self.mark)
        self.assertIn('role="alert"', page)
        self.assertEqual(self.page().count("<article"), before)

    def test_a_message_that_is_too_long_is_refused(self):
        _, _, page = self.visitor.write(self.mark + "x" * 280)
        self.assertIn('role="alert"', page)
        self.assertNotIn(self.mark + "xxx</p>", Visitor().open("/")[2])
        self.assertNotIn("x" * 281, Visitor().open("/")[2])

    def test_280_letters_fit_whatever_the_language(self):
        message = self.mark + "ž" * (280 - len(self.mark))
        self.visitor.write(message)
        self.assertIn(message, html.unescape(self.page()))

    def test_a_form_of_another_website_is_refused(self):
        """Another website can send the form, but doesn't know what is hidden in it."""
        self.visitor.write(f"Forged {self.mark}", hidden=False)
        self.assertNotIn(self.mark, Visitor().open("/")[2])

    def test_private_files_stay_private(self):
        for path in PRIVATE:
            with self.subTest(path=path):
                self.assertGreaterEqual(self.visitor.open(path)[0], 400)


if __name__ == "__main__":
    wait()
    unittest.main(verbosity=2)
