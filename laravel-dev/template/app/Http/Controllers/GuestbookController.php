<?php

namespace App\Http\Controllers;

use App\Models\Message;
use Illuminate\Contracts\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class GuestbookController
{
    public function index(): View
    {
        return view('guestbook', ['entries' => Message::latest('id')->limit(20)->get()]);
    }

    public function store(Request $request): RedirectResponse
    {
        // refused messages go back to the form, with the reason
        Message::create($request->validate([
            'name' => ['required', 'string', 'max:50'],
            'message' => ['required', 'string', 'max:280'],
        ]));

        return to_route('guestbook');
    }
}
