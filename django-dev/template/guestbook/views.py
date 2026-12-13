from django.conf import settings
from django.shortcuts import redirect, render
from django.views.decorators.http import require_http_methods

from .forms import MessageForm
from .models import Message


@require_http_methods(["GET", "HEAD", "POST"])
def page(request):
    form = MessageForm(request.POST or None)
    if request.method == "POST" and form.is_valid():
        form.save()
        return redirect("guestbook")  # a reload of the page would send the form again otherwise
    return render(request, "guestbook/page.html", {
        "form": form,
        "entries": Message.objects.all()[:20],
        "version": settings.APP_VERSION,
    }, status=422 if form.errors else 200)
