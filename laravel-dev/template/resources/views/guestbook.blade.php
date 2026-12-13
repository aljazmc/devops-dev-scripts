<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width">
    <title>Guestbook</title>
    @vite('resources/css/app.css')
</head>
<body>
    <main>
        <h1>Guestbook</h1>
        <form method="post" action="{{ route('guestbook') }}">
            @csrf
            @foreach ($errors->all() as $error)
                <p role="alert">{{ $error }}</p>
            @endforeach
            <label>Name <input name="name" maxlength="50" required value="{{ old('name') }}"></label>
            <label>Message <textarea name="message" maxlength="280" required>{{ old('message') }}</textarea></label>
            <button>Send</button>
        </form>
        @foreach ($entries as $entry)
            <article>
                <p>{{ $entry->message }}</p>
                <footer>{{ $entry->name }}, <time>{{ $entry->created_at }}</time></footer>
            </article>
        @endforeach
    </main>
    <footer>Deployed from {{ config('guestbook.version') }}</footer>
</body>
</html>
